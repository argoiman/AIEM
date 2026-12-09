from datetime import UTC, datetime

from httpx import AsyncClient


def _auth(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


async def _register(client: AsyncClient, email: str, name: str) -> dict[str, object]:
    resp = await client.post(
        "/api/v1/auth/register",
        json={"email": email, "password": "StrongPass123!", "full_name": name},
    )
    assert resp.status_code == 201, resp.text
    return resp.json()["data"]


async def _setup_pkkmb_team(client: AsyncClient) -> dict[str, object]:
    leader = await _register(client, "p3_ketua@example.com", "Ketua P3")
    sekretaris = await _register(client, "p3_sek@example.com", "Sekretaris")
    bendahara = await _register(client, "p3_ben@example.com", "Bendahara")
    prod = await _register(client, "p3_prod@example.com", "Production")
    koor_log = await _register(client, "p3_koor_log@example.com", "Koor Logistik")
    staff_log = await _register(client, "p3_staff_log@example.com", "Staff Logistik")

    pid = (
        await client.post(
            "/api/v1/projects",
            headers=_auth(leader["access_token"]),
            json={"name": "PKKMB Pipeline P3", "template_key": "pkkmb"},
        )
    ).json()["data"]["id"]

    divs = (
        await client.get(f"/api/v1/projects/{pid}/divisions", headers=_auth(leader["access_token"]))
    ).json()["data"]
    by_name = {d["name"]: d["id"] for d in divs}

    async def join(user: dict[str, object], role: str, div_name: str) -> None:
        inv = (
            await client.post(
                f"/api/v1/projects/{pid}/invitations",
                headers=_auth(leader["access_token"]),
                json={"target_role": role, "division_id": by_name[div_name]},
            )
        ).json()["data"]
        res = await client.post(
            "/api/v1/invitations/accept",
            headers=_auth(user["access_token"]),
            json={"token": inv["token"]},
        )
        assert res.status_code == 201, res.text

    await join(sekretaris, "division_coordinator", "Sekretaris")
    await join(bendahara, "division_coordinator", "Bendahara")
    await join(prod, "division_coordinator", "Production & Stage Management")
    await join(koor_log, "division_coordinator", "Logistik")
    await join(staff_log, "division_member", "Logistik")

    return {
        "pid": pid,
        "leader": leader,
        "sekretaris": sekretaris,
        "bendahara": bendahara,
        "prod": prod,
        "koor_log": koor_log,
        "staff_log": staff_log,
    }


async def test_document_request_approval_and_internal_stamp(client: AsyncClient) -> None:
    env = await _setup_pkkmb_team(client)
    pid = env["pid"]

    req = (
        await client.post(
            f"/api/v1/projects/{pid}/document-requests",
            headers=_auth(env["staff_log"]["access_token"]),
            json={"letter_type": "peminjaman_aula", "title": "Surat Peminjaman Aula"},
        )
    ).json()["data"]
    assert req["status"] == "queued"

    await client.patch(
        f"/api/v1/projects/{pid}/document-requests/{req['id']}",
        headers=_auth(env["sekretaris"]["access_token"]),
        json={"draft_file_ref": "drafts/surat-aula-v1.pdf"},
    )
    sub = await client.post(
        f"/api/v1/projects/{pid}/document-requests/{req['id']}/submit",
        headers=_auth(env["sekretaris"]["access_token"]),
    )
    assert sub.status_code == 200
    assert sub.json()["data"]["status"] == "submitted"

    # Non-leader CANNOT approve
    bad = await client.post(
        f"/api/v1/projects/{pid}/document-requests/{req['id']}/approve",
        headers=_auth(env["sekretaris"]["access_token"]),
    )
    assert bad.status_code == 403

    # Leader approves -> internal validation stamp generated + stored in vault
    ok_app = await client.post(
        f"/api/v1/projects/{pid}/document-requests/{req['id']}/approve",
        headers=_auth(env["leader"]["access_token"]),
    )
    assert ok_app.status_code == 200
    data = ok_app.json()["data"]
    assert data["request"]["status"] == "approved"
    assert data["request"]["internal_stamp_code"].startswith("AIEM-INT-")
    assert data["document"]["internal_stamp_code"] == data["request"]["internal_stamp_code"]


async def test_blueprint_validation_smart_upsert_preserves_logistics_and_links_rab(
    client: AsyncClient,
) -> None:
    env = await _setup_pkkmb_team(client)
    pid = env["pid"]
    prod_tok = env["prod"]["access_token"]
    log_tok = env["koor_log"]["access_token"]
    ben_tok = env["bendahara"]["access_token"]

    # 1. Invalid geometry (x + width > room_width) fails validation & cannot confirm
    bad_bp = (
        await client.post(
            f"/api/v1/projects/{pid}/blueprints",
            headers=_auth(prod_tok),
            json={
                "name": "Denah Aula",
                "room_width": "20.00",
                "room_height": "12.00",
                "elements": [
                    {
                        "source_element_id": "stage-001",
                        "element_type": "stage",
                        "label": "Panggung Utama",
                        "x": "18.00",
                        "y": "1.00",
                        "width": "5.00",
                        "height": "3.00",
                        "quantity": 1,
                    }
                ],
            },
        )
    ).json()["data"]

    val_bad = (
        await client.post(
            f"/api/v1/projects/{pid}/blueprints/{bad_bp['id']}/validate",
            headers=_auth(prod_tok),
        )
    ).json()["data"]
    assert val_bad["valid"] is False

    confirm_bad = await client.post(
        f"/api/v1/projects/{pid}/blueprints/{bad_bp['id']}/confirm",
        headers=_auth(prod_tok),
    )
    assert confirm_bad.status_code == 422

    # 2. Fix geometry (2 valid elements), confirm, and sync to Logistics
    await client.patch(
        f"/api/v1/projects/{pid}/blueprints/{bad_bp['id']}",
        headers=_auth(prod_tok),
        json={
            "elements": [
                {
                    "source_element_id": "stage-001",
                    "element_type": "stage",
                    "label": "Panggung Utama",
                    "x": "2.00",
                    "y": "1.00",
                    "width": "8.00",
                    "height": "3.00",
                    "quantity": 1,
                },
                {
                    "source_element_id": "booth-001",
                    "element_type": "booth",
                    "label": "Booth Sponsor",
                    "x": "1.00",
                    "y": "6.00",
                    "width": "3.00",
                    "height": "2.00",
                    "quantity": 2,
                },
            ]
        },
    )
    assert (
        await client.post(
            f"/api/v1/projects/{pid}/blueprints/{bad_bp['id']}/confirm",
            headers=_auth(prod_tok),
        )
    ).status_code == 200

    sync1 = (
        await client.post(
            f"/api/v1/projects/{pid}/blueprints/{bad_bp['id']}/sync-logistics",
            headers=_auth(prod_tok),
        )
    ).json()["data"]
    assert sync1["created"] == 2

    # Logistics classifies stage-001 as 'rent' (Paid -> auto-creates draft RAB item!)
    items = (
        await client.get(f"/api/v1/projects/{pid}/logistics/items", headers=_auth(log_tok))
    ).json()["data"]
    stage_item = next(i for i in items if i["source_element_id"] == "stage-001")
    await client.patch(
        f"/api/v1/projects/{pid}/logistics/items/{stage_item['id']}",
        headers=_auth(log_tok),
        json={
            "cost_category": "rent",
            "estimated_unit_price": "500000.00",
            "vendor_name": "CV Panggung Jaya",
            "readiness_status": "ready",
        },
    )

    # Check RAB automatically received the paid logistics item
    budgets = (await client.get(f"/api/v1/projects/{pid}/budgets", headers=_auth(ben_tok))).json()[
        "data"
    ]
    assert len(budgets) == 1
    assert budgets[0]["items"][0]["source_type"] == "logistics"
    assert budgets[0]["items"][0]["estimated_total"] == "500000.00"

    # 3. Production updates stage-001 quantity to 2 and removes booth-001 -> re-confirm & re-sync
    await client.patch(
        f"/api/v1/projects/{pid}/blueprints/{bad_bp['id']}",
        headers=_auth(prod_tok),
        json={
            "elements": [
                {
                    "source_element_id": "stage-001",
                    "element_type": "stage",
                    "label": "Panggung Utama Besar",
                    "x": "2.00",
                    "y": "1.00",
                    "width": "8.00",
                    "height": "3.00",
                    "quantity": 2,
                }
            ]
        },
    )
    await client.post(
        f"/api/v1/projects/{pid}/blueprints/{bad_bp['id']}/confirm",
        headers=_auth(prod_tok),
    )
    sync2 = (
        await client.post(
            f"/api/v1/projects/{pid}/blueprints/{bad_bp['id']}/sync-logistics",
            headers=_auth(prod_tok),
        )
    ).json()["data"]
    assert sync2["created"] == 0
    assert sync2["updated"] == 1
    assert sync2["marked_needs_review"] == 1

    items_after = (
        await client.get(f"/api/v1/projects/{pid}/logistics/items", headers=_auth(log_tok))
    ).json()["data"]
    assert len(items_after) == 2  # booth-001 NOT auto-deleted!
    stage_after = next(i for i in items_after if i["source_element_id"] == "stage-001")
    booth_after = next(i for i in items_after if i["source_element_id"] == "booth-001")

    # Blueprint-owned fields updated; Logistics-owned fields STRICTLY PRESERVED!
    assert stage_after["name"] == "Panggung Utama Besar"
    assert stage_after["quantity"] == 2
    assert stage_after["estimated_total"] == "1000000.00"
    assert stage_after["cost_category"] == "rent"
    assert stage_after["vendor_name"] == "CV Panggung Jaya"
    assert stage_after["readiness_status"] == "ready"
    assert booth_after["sync_status"] == "needs_review"

    # Logistics Check-Out & Check-In
    co = await client.post(
        f"/api/v1/projects/{pid}/logistics/items/{stage_after['id']}/checkout",
        headers=_auth(log_tok),
        json={"quantity": 1, "condition_notes": "Baik"},
    )
    assert co.status_code == 201


async def test_finance_reimbursement_two_paths_anti_double_commit_and_excel(
    client: AsyncClient,
) -> None:
    env = await _setup_pkkmb_team(client)
    pid = env["pid"]
    leader_tok = env["leader"]["access_token"]
    ben_tok = env["bendahara"]["access_token"]
    koor_log_tok = env["koor_log"]["access_token"]
    staff_log_tok = env["staff_log"]["access_token"]

    # Staff Logistik CANNOT read budgets or transactions -> 403
    assert (
        await client.get(f"/api/v1/projects/{pid}/budgets", headers=_auth(staff_log_tok))
    ).status_code == 403
    assert (
        await client.get(f"/api/v1/projects/{pid}/transactions", headers=_auth(staff_log_tok))
    ).status_code == 403

    # Create RAB + item + approve by Leader
    budget = (
        await client.post(
            f"/api/v1/projects/{pid}/budgets",
            headers=_auth(ben_tok),
            json={"title": "RAB PKKMB 2026", "budget_cap": "5000000.00"},
        )
    ).json()["data"]
    budget = (
        await client.post(
            f"/api/v1/projects/{pid}/budgets/{budget['id']}/items",
            headers=_auth(ben_tok),
            json={"name": "Baterai Mic", "quantity": 1, "unit_price": "100000.00"},
        )
    ).json()["data"]
    b_item_id = budget["items"][0]["id"]
    assert (
        await client.post(
            f"/api/v1/projects/{pid}/budgets/{budget['id']}/approve",
            headers=_auth(leader_tok),
        )
    ).status_code == 200

    # Path A: Within RAB cap -> directly pending_treasurer
    r_in = (
        await client.post(
            f"/api/v1/projects/{pid}/reimbursements",
            headers=_auth(staff_log_tok),
            json={
                "title": "Beli Baterai Mic",
                "amount": "80000.00",
                "expense_date": datetime.now(UTC).isoformat(),
                "budget_item_id": b_item_id,
            },
        )
    ).json()["data"]
    assert r_in["requires_coordinator_approval"] is False
    assert r_in["status"] == "pending_treasurer"

    # Path B: Outside RAB -> pending_coordinator first
    r_out = (
        await client.post(
            f"/api/v1/projects/{pid}/reimbursements",
            headers=_auth(staff_log_tok),
            json={
                "title": "Beli Lakban Darurat",
                "amount": "50000.00",
                "expense_date": datetime.now(UTC).isoformat(),
            },
        )
    ).json()["data"]
    assert r_out["requires_coordinator_approval"] is True
    assert r_out["status"] == "pending_coordinator"

    # Treasurer CANNOT verify r_out before Coordinator approval -> 409
    early_verify = await client.post(
        f"/api/v1/projects/{pid}/reimbursements/{r_out['id']}/verify",
        headers=_auth(ben_tok),
    )
    assert early_verify.status_code == 409

    # Coordinator reviews r_out -> moves to pending_treasurer -> Treasurer verifies
    assert (
        await client.post(
            f"/api/v1/projects/{pid}/reimbursements/{r_out['id']}/review",
            headers=_auth(koor_log_tok),
        )
    ).status_code == 200
    ver = await client.post(
        f"/api/v1/projects/{pid}/reimbursements/{r_out['id']}/verify",
        headers=_auth(ben_tok),
    )
    assert ver.status_code == 200
    assert ver.json()["data"]["transaction"]["amount"] == "50000.00"

    # Re-verifying the same reimbursement MUST fail (anti-double-commit) -> 409
    dup_ver = await client.post(
        f"/api/v1/projects/{pid}/reimbursements/{r_out['id']}/verify",
        headers=_auth(ben_tok),
    )
    assert dup_ver.status_code == 409

    # CSV Import Preview (1 valid row + 1 invalid row) -> Commit -> XLSX Export
    csv_data = b"name,category,quantity,unit_price\nSpanduk,pubdok,2,150000\nInvalidRow,ops,0,-5\n"
    prev = (
        await client.post(
            f"/api/v1/projects/{pid}/finance/import-preview?budget_id={budget['id']}",
            headers=_auth(ben_tok),
            files={"file": ("rab.csv", csv_data, "text/csv")},
        )
    ).json()["data"]
    assert prev["valid_count"] == 1
    assert prev["error_count"] == 1

    comm = (
        await client.post(
            f"/api/v1/projects/{pid}/finance/import-commit",
            headers=_auth(ben_tok),
            json={"batch_id": prev["batch_id"]},
        )
    ).json()["data"]
    assert comm["imported_items"] == 1

    exp = await client.get(f"/api/v1/projects/{pid}/finance/export", headers=_auth(ben_tok))
    assert exp.status_code == 200
    assert exp.content[:2] == b"PK"  # valid XLSX zip signature
