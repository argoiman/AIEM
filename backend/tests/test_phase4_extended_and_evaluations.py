from datetime import UTC, datetime, timedelta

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


async def _setup_p4_team(client: AsyncClient) -> dict[str, object]:
    leader = await _register(client, "p4_ketua@example.com", "Ketua P4")
    koor_pub = await _register(client, "p4_pubdok@example.com", "Koor Pubdok")
    koor_med = await _register(client, "p4_medis@example.com", "Koor Medis")
    koor_sec = await _register(client, "p4_sec@example.com", "Koor Keamanan")
    staff_acara = await _register(client, "p4_acara@example.com", "Staff Acara")

    pid = (
        await client.post(
            "/api/v1/projects",
            headers=_auth(leader["access_token"]),
            json={
                "name": "PKKMB 2026 P4",
                "template_key": "pkkmb",
                "event_date": (datetime.now(UTC) + timedelta(days=14)).isoformat(),
            },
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
        acc = await client.post(
            "/api/v1/invitations/accept",
            headers=_auth(user["access_token"]),
            json={"token": inv["token"]},
        )
        assert acc.status_code == 201, acc.text

    await join(koor_pub, "division_coordinator", "Publikasi & Dokumentasi")
    await join(koor_med, "division_coordinator", "Medis")
    await join(koor_sec, "division_coordinator", "Kedisiplinan & Keamanan")
    await join(staff_acara, "division_member", "Acara")

    return {
        "pid": pid,
        "by_name": by_name,
        "leader": leader,
        "koor_pub": koor_pub,
        "koor_med": koor_med,
        "koor_sec": koor_sec,
        "staff_acara": staff_acara,
    }


async def test_pubdok_medical_and_restricted_security_incidents(client: AsyncClient) -> None:
    env = await _setup_p4_team(client)
    pid = env["pid"]
    leader_tok = env["leader"]["access_token"]
    pub_tok = env["koor_pub"]["access_token"]
    med_tok = env["koor_med"]["access_token"]
    sec_tok = env["koor_sec"]["access_token"]
    acara_tok = env["staff_acara"]["access_token"]

    # Pubdok derives shot-list idempotently from Rundown
    await client.post(
        f"/api/v1/projects/{pid}/rundown/sessions",
        headers=_auth(leader_tok),
        json={
            "title": "Opening Ceremony",
            "category": "opening",
            "planned_start_at": (datetime.now(UTC) + timedelta(days=14)).isoformat(),
            "planned_duration_minutes": 30,
        },
    )
    gen1 = (
        await client.post(
            f"/api/v1/projects/{pid}/pubdok/shot-list/generate-from-rundown",
            headers=_auth(pub_tok),
        )
    ).json()["data"]
    assert gen1["created_shots"] == 1
    gen2 = (
        await client.post(
            f"/api/v1/projects/{pid}/pubdok/shot-list/generate-from-rundown",
            headers=_auth(pub_tok),
        )
    ).json()["data"]
    assert gen2["created_shots"] == 0  # idempotent!

    # Medical P3K supply -> auto-links to draft RAB + tracks stock movement
    sup = (
        await client.post(
            f"/api/v1/projects/{pid}/medical/supplies",
            headers=_auth(med_tok),
            json={
                "name": "Plester Luka",
                "unit": "box",
                "initial_stock": 10,
                "estimated_unit_cost": "15000.00",
            },
        )
    ).json()["data"]
    assert "non-klinis" in sup["disclaimer"].lower()

    mv = (
        await client.post(
            f"/api/v1/projects/{pid}/medical/stock-movements",
            headers=_auth(med_tok),
            json={"supply_id": sup["id"], "movement_type": "used", "quantity": 3},
        )
    ).json()["data"]
    assert mv["current_stock"] == 7

    # Security Ops: Restricted incident report
    inc = await client.post(
        f"/api/v1/projects/{pid}/security/incidents",
        headers=_auth(sec_tok),
        json={"category": "tata_tertib", "location": "Gate A", "summary": "Keterlambatan masuk"},
    )
    assert inc.status_code == 201

    # Ordinary member CANNOT read restricted incidents -> 403!
    bad_read = await client.get(
        f"/api/v1/projects/{pid}/security/incidents",
        headers=_auth(acara_tok),
    )
    assert bad_read.status_code == 403

    # Leader CAN read restricted incidents
    ok_read = await client.get(
        f"/api/v1/projects/{pid}/security/incidents",
        headers=_auth(leader_tok),
    )
    assert ok_read.status_code == 200
    assert len(ok_read.json()["data"]) == 1


async def test_chat_rooms_rbac_and_ws_ticket(client: AsyncClient) -> None:
    env = await _setup_p4_team(client)
    pid = env["pid"]
    leader_tok = env["leader"]["access_token"]
    pub_tok = env["koor_pub"]["access_token"]
    acara_tok = env["staff_acara"]["access_token"]

    # Create BPH & Coordinators room
    room = (
        await client.post(
            f"/api/v1/projects/{pid}/communications/rooms",
            headers=_auth(leader_tok),
            json={"room_type": "bph_coordinators", "name": "Rapat BPH & Koor"},
        )
    ).json()["data"]

    # Coordinator CAN send message
    ok_msg = await client.post(
        f"/api/v1/projects/{pid}/communications/rooms/{room['id']}/messages",
        headers=_auth(pub_tok),
        json={"content": "Pubdok siap cetak nametag."},
    )
    assert ok_msg.status_code == 201

    # Ordinary division_member CANNOT read or send in bph_coordinators room -> 403
    bad_msg = await client.get(
        f"/api/v1/projects/{pid}/communications/rooms/{room['id']}/messages",
        headers=_auth(acara_tok),
    )
    assert bad_msg.status_code == 403

    # One-time WS ticket issuance for authorized member
    ticket = await client.post(
        f"/api/v1/projects/{pid}/ws/ticket",
        headers=_auth(acara_tok),
    )
    assert ticket.status_code == 200
    assert len(ticket.json()["data"]["ticket"]) >= 20


async def test_project_evaluation_snapshot_and_create_from_previous_v11(
    client: AsyncClient,
) -> None:
    env = await _setup_p4_team(client)
    pid = env["pid"]
    leader_tok = env["leader"]["access_token"]
    acara_tok = env["staff_acara"]["access_token"]
    div_acara_id = env["by_name"]["Acara"]

    # Add a task with PIC and a rundown session to Event 1
    await client.post(
        f"/api/v1/projects/{pid}/tasks",
        headers=_auth(leader_tok),
        json={
            "division_id": div_acara_id,
            "title": "Booking MC",
            "relative_deadline_days": -7,
            "assignee_ids": [env["staff_acara"]["user"]["id"]],
        },
    )
    await client.post(
        f"/api/v1/projects/{pid}/rundown/sessions",
        headers=_auth(leader_tok),
        json={
            "title": "Sesi Materi Inti",
            "category": "material",
            "planned_start_at": (datetime.now(UTC) + timedelta(days=14)).isoformat(),
            "planned_duration_minutes": 45,
        },
    )

    # Compute deterministic Index-Once evaluation snapshot
    ev_resp = await client.post(
        f"/api/v1/projects/{pid}/evaluation/compute",
        headers=_auth(leader_tok),
    )
    assert ev_resp.status_code == 200
    ev = ev_resp.json()["data"]
    assert "acara" in ev["metrics"]["tasks_by_function"]
    assert len(ev["rule_based_findings"]) >= 1

    # Non-leader CANNOT create project from previous event -> 403
    bad_inherit = await client.post(
        "/api/v1/projects/from-previous",
        headers=_auth(acara_tok),
        json={"source_project_id": pid, "name": "Unauthorized Clone"},
    )
    assert bad_inherit.status_code == 403

    # Leader creates Event 2 from Event 1
    new_event_date = datetime.now(UTC) + timedelta(days=365)
    p2_resp = await client.post(
        "/api/v1/projects/from-previous",
        headers=_auth(leader_tok),
        json={
            "source_project_id": pid,
            "name": "PKKMB 2027",
            "event_date": new_event_date.isoformat(),
        },
    )
    assert p2_resp.status_code == 201
    pid2 = p2_resp.json()["data"]["id"]

    # Inherited tasks have NO PICs (no PII copied!) and source_type == 'template'
    p2_tasks = (
        await client.get(f"/api/v1/projects/{pid2}/tasks", headers=_auth(leader_tok))
    ).json()["data"]
    assert len(p2_tasks) == 1
    assert p2_tasks[0]["source_type"] == "template"
    assert p2_tasks[0]["assignee_ids"] == []
    assert p2_tasks[0]["due_at"] is not None

    # Lessons card surfaces findings from previous event
    lessons = (
        await client.get(
            f"/api/v1/projects/{pid2}/lessons-from-previous",
            headers=_auth(leader_tok),
        )
    ).json()["data"]
    assert lessons["has_previous_event"] is True
    assert lessons["source_project_id"] == pid
    assert len(lessons["findings"]) >= 1
