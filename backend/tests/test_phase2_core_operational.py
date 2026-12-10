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


async def _setup_project_with_team(client: AsyncClient) -> dict[str, object]:
    leader = await _register(client, "p2_ketua@example.com", "Ketua P2")
    koorlap = await _register(client, "p2_koorlap@example.com", "Koorlap P2")
    koor_log = await _register(client, "p2_koor_log@example.com", "Koor Logistik")
    staff_acara = await _register(client, "p2_staff_acara@example.com", "Staff Acara")

    proj_id = (
        await client.post(
            "/api/v1/projects",
            headers=_auth(leader["access_token"]),
            json={"name": "Seminar AIEM P2", "template_key": "seminar_workshop"},
        )
    ).json()["data"]["id"]

    divs = (
        await client.get(
            f"/api/v1/projects/{proj_id}/divisions",
            headers=_auth(leader["access_token"]),
        )
    ).json()["data"]
    div_acara = next(d for d in divs if d["name"] == "Acara")
    div_log = next(d for d in divs if "Logistik" in d["name"])

    async def invite_and_join(user: dict[str, object], role: str, div_id: str | None) -> None:
        inv = (
            await client.post(
                f"/api/v1/projects/{proj_id}/invitations",
                headers=_auth(leader["access_token"]),
                json={"target_role": role, "division_id": div_id},
            )
        ).json()["data"]
        acc = await client.post(
            "/api/v1/invitations/accept",
            headers=_auth(user["access_token"]),
            json={"token": inv["token"]},
        )
        assert acc.status_code == 201, acc.text

    await invite_and_join(koorlap, "field_coordinator", None)
    await invite_and_join(koor_log, "division_coordinator", div_log["id"])
    await invite_and_join(staff_acara, "division_member", div_acara["id"])

    return {
        "project_id": proj_id,
        "leader": leader,
        "koorlap": koorlap,
        "koor_log": koor_log,
        "staff_acara": staff_acara,
        "div_acara": div_acara,
        "div_log": div_log,
    }


async def test_tasks_requests_dependencies_and_deterministic_progress(client: AsyncClient) -> None:
    env = await _setup_project_with_team(client)
    pid = env["project_id"]
    leader_tok = env["leader"]["access_token"]
    koor_log_tok = env["koor_log"]["access_token"]
    koorlap_tok = env["koorlap"]["access_token"]
    staff_acara_tok = env["staff_acara"]["access_token"]
    div_acara_id = env["div_acara"]["id"]
    div_log_id = env["div_log"]["id"]

    # Zero-denominator safety: initially 0.0 (never NaN)
    prog0_resp = await client.get(f"/api/v1/projects/{pid}/progress", headers=_auth(leader_tok))
    prog0 = prog0_resp.json()["data"]
    assert prog0["overall_progress_percent"] == 0.0

    # Create task in Acara with 2 checklists (1 done) + 1 fulfilled deliverable -> 2/3 = 66.67%
    t1 = (
        await client.post(
            f"/api/v1/projects/{pid}/tasks",
            headers=_auth(staff_acara_tok),
            json={"division_id": div_acara_id, "title": "Susun konsep acara"},
        )
    ).json()["data"]
    c1 = (
        await client.post(
            f"/api/v1/projects/{pid}/tasks/{t1['id']}/checklists",
            headers=_auth(staff_acara_tok),
            json={"title": "Draft tema"},
        )
    ).json()["data"]
    await client.post(
        f"/api/v1/projects/{pid}/tasks/{t1['id']}/checklists",
        headers=_auth(staff_acara_tok),
        json={"title": "Finalisasi MC"},
    )
    await client.patch(
        f"/api/v1/projects/{pid}/tasks/{t1['id']}/checklists/{c1['id']}",
        headers=_auth(staff_acara_tok),
        json={"is_done": True},
    )

    deliv = (
        await client.post(
            f"/api/v1/projects/{pid}/deliverables",
            headers=_auth(leader_tok),
            json={
                "division_id": div_acara_id,
                "module_key": "rundown_coordination",
                "title": "Rundown tersedia",
            },
        )
    ).json()["data"]
    await client.patch(
        f"/api/v1/projects/{pid}/deliverables/{deliv['id']}",
        headers=_auth(staff_acara_tok),
        json={"is_fulfilled": True},
    )

    # Create a cancelled task with a checklist — MUST be excluded from progress!
    t_cancel = (
        await client.post(
            f"/api/v1/projects/{pid}/tasks",
            headers=_auth(staff_acara_tok),
            json={"division_id": div_acara_id, "title": "Tugas batal"},
        )
    ).json()["data"]
    await client.post(
        f"/api/v1/projects/{pid}/tasks/{t_cancel['id']}/checklists",
        headers=_auth(staff_acara_tok),
        json={"title": "Checklist tidak dihitung"},
    )
    await client.post(
        f"/api/v1/projects/{pid}/tasks/{t_cancel['id']}/status",
        headers=_auth(staff_acara_tok),
        json={"status": "cancelled"},
    )

    # Inter-division Task Request: Acara asks Logistik for 2 microphones
    req = (
        await client.post(
            f"/api/v1/projects/{pid}/task-requests",
            headers=_auth(staff_acara_tok),
            json={"to_division_id": div_log_id, "title": "Siapkan 2 mikrofon"},
        )
    ).json()["data"]
    assert req["status"] == "requested"

    assert req["from_division_id"] == div_acara_id
    assert req["to_division_id"] == div_log_id

    # Member cannot spoof the source division
    member_spoof = await client.post(
        f"/api/v1/projects/{pid}/task-requests",
        headers=_auth(staff_acara_tok),
        json={
            "from_division_id": div_log_id,
            "to_division_id": div_log_id,
            "title": "Percobaan spoof member",
        },
    )
    assert member_spoof.status_code == 403

    # Coordinator cannot spoof the source division
    coord_spoof = await client.post(
        f"/api/v1/projects/{pid}/task-requests",
        headers=_auth(koor_log_tok),
        json={
            "from_division_id": div_acara_id,
            "to_division_id": div_acara_id,
            "title": "Percobaan spoof coordinator",
        },
    )
    assert coord_spoof.status_code == 403

    # Source and target divisions cannot be the same
    same_division = await client.post(
        f"/api/v1/projects/{pid}/task-requests",
        headers=_auth(staff_acara_tok),
        json={
            "to_division_id": div_acara_id,
            "title": "Permintaan ke divisi sendiri",
        },
    )
    assert same_division.status_code == 400

    # Project Leader must provide a source division
    leader_missing_source = await client.post(
        f"/api/v1/projects/{pid}/task-requests",
        headers=_auth(leader_tok),
        json={
            "to_division_id": div_log_id,
            "title": "Permintaan tanpa sumber",
        },
    )
    assert leader_missing_source.status_code == 400

    # Project Leader can explicitly choose the source division
    leader_request_resp = await client.post(
        f"/api/v1/projects/{pid}/task-requests",
        headers=_auth(leader_tok),
        json={
            "from_division_id": div_acara_id,
            "to_division_id": div_log_id,
            "title": "Permintaan dari Ketua",
        },
    )
    assert leader_request_resp.status_code == 201, leader_request_resp.text
    leader_request = leader_request_resp.json()["data"]
    assert leader_request["from_division_id"] == div_acara_id
    assert leader_request["to_division_id"] == div_log_id

    # Field Coordinator cannot create task requests
    field_coord_request = await client.post(
        f"/api/v1/projects/{pid}/task-requests",
        headers=_auth(koorlap_tok),
        json={
            "from_division_id": div_acara_id,
            "to_division_id": div_log_id,
            "title": "Permintaan dari Koorlap",
        },
    )
    assert field_coord_request.status_code == 403

    # Staff Acara cannot accept a request meant for Logistik -> 403
    bad_resp = await client.post(
        f"/api/v1/projects/{pid}/task-requests/{req['id']}/respond",
        headers=_auth(staff_acara_tok),
        json={"decision": "accept"},
    )
    assert bad_resp.status_code == 403

    # Logistik Coordinator accepts request
    acc_resp = await client.post(
        f"/api/v1/projects/{pid}/task-requests/{req['id']}/respond",
        headers=_auth(koor_log_tok),
        json={"decision": "accept", "assignee_ids": [env["koor_log"]["user"]["id"]]},
    )
    assert acc_resp.status_code == 200
    assert acc_resp.json()["data"]["status"] == "accepted"

    # Add dependency: t1 depends on req's task -> req's task appears in blocker_task_ids
    dep_resp = await client.post(
        f"/api/v1/projects/{pid}/tasks/{t1['id']}/dependencies",
        headers=_auth(staff_acara_tok),
        json={"depends_on_task_id": req["task_id"]},
    )
    assert dep_resp.status_code == 201

    prog = (await client.get(f"/api/v1/projects/{pid}/progress", headers=_auth(leader_tok))).json()[
        "data"
    ]
    acara_prog = next(d for d in prog["divisions"] if d["division_id"] == div_acara_id)
    assert acara_prog["progress_percent"] == 66.67
    assert req["task_id"] in prog["blocker_task_ids"]


async def test_meeting_notes_v11_conversion_drift_and_visibility(client: AsyncClient) -> None:
    env = await _setup_project_with_team(client)
    pid = env["project_id"]
    leader_tok = env["leader"]["access_token"]
    koor_log_tok = env["koor_log"]["access_token"]
    staff_acara_tok = env["staff_acara"]["access_token"]
    div_acara_id = env["div_acara"]["id"]
    div_log_id = env["div_log"]["id"]

    # 1. Create Pleno meeting note with Action Item -> publish -> auto converts to Task
    note_resp = await client.post(
        f"/api/v1/projects/{pid}/meeting-notes",
        headers=_auth(leader_tok),
        json={
            "note_type": "pleno",
            "title": "Rapat Pleno Perdana",
            "meeting_at": datetime.now(UTC).isoformat(),
            "sections": [
                {
                    "division_id": div_log_id,
                    "title": "Pembahasan Logistik",
                    "content": "Booking aula kampus.",
                }
            ],
            "decisions": [{"decision_number": 1, "content": "Tanggal acara 20 Desember."}],
            "action_items": [
                {
                    "description": "Booking aula kampus",
                    "division_id": div_log_id,
                    "pic_user_id": env["koor_log"]["user"]["id"],
                }
            ],
        },
    )
    assert note_resp.status_code == 201
    note = note_resp.json()["data"]
    assert note["status"] == "draft"

    pub_resp = await client.post(
        f"/api/v1/projects/{pid}/meeting-notes/{note['id']}/publish",
        headers=_auth(leader_tok),
        json={"auto_convert_action_items": True},
    )
    assert pub_resp.status_code == 200
    pub_note = pub_resp.json()["data"]
    assert pub_note["status"] == "published"
    act = pub_note["action_items"][0]
    assert act["task_id"] is not None
    assert act["has_drift"] is False

    # Editing converted action item flags has_drift=True WITHOUT overwriting division task
    upd_act = (
        await client.patch(
            f"/api/v1/projects/{pid}/meeting-notes/{note['id']}/action-items/{act['id']}",
            headers=_auth(leader_tok),
            json={"description": "Booking aula + sound system"},
        )
    ).json()["data"]
    assert upd_act["has_drift"] is True

    linked_task = (
        await client.get(
            f"/api/v1/projects/{pid}/tasks/{act['task_id']}",
            headers=_auth(koor_log_tok),
        )
    ).json()["data"]
    assert linked_task["title"] == "Booking aula kampus"  # preserved!
    assert linked_task["source_type"] == "meeting_note"

    # 2. Visibility test: Internal division note for Logistik MUST NOT be readable by Acara member
    internal_resp = await client.post(
        f"/api/v1/projects/{pid}/meeting-notes",
        headers=_auth(koor_log_tok),
        json={
            "note_type": "division_internal",
            "title": "Rapat Internal Logistik",
            "division_id": div_log_id,
            "meeting_at": datetime.now(UTC).isoformat(),
        },
    )
    assert internal_resp.status_code == 201
    internal_id = internal_resp.json()["data"]["id"]

    forbidden = await client.get(
        f"/api/v1/projects/{pid}/meeting-notes/{internal_id}",
        headers=_auth(staff_acara_tok),
    )
    assert forbidden.status_code == 403

    # Leader CAN read internal division note
    leader_read = await client.get(
        f"/api/v1/projects/{pid}/meeting-notes/{internal_id}",
        headers=_auth(leader_tok),
    )
    assert leader_read.status_code == 200
    assert div_acara_id != div_log_id


async def test_rundown_two_layers_f1_delta_and_schedule_shift(client: AsyncClient) -> None:
    env = await _setup_project_with_team(client)
    pid = env["project_id"]
    koorlap_tok = env["koorlap"]["access_token"]
    staff_acara_tok = env["staff_acara"]["access_token"]

    base_time = datetime.now(UTC) + timedelta(hours=1)
    s1 = (
        await client.post(
            f"/api/v1/projects/{pid}/rundown/sessions",
            headers=_auth(staff_acara_tok),  # Acara has rundown_coordination module
            json={
                "title": "Pembukaan",
                "category": "opening",
                "planned_start_at": base_time.isoformat(),
                "planned_duration_minutes": 15,
                "public_notes": "Sambutan Ketua",
                "core_committee_notes": "Cek mic wireless cadangan",
                "leader_attendance_required": True,
            },
        )
    ).json()["data"]
    s2 = (
        await client.post(
            f"/api/v1/projects/{pid}/rundown/sessions",
            headers=_auth(staff_acara_tok),
            json={
                "title": "Sesi Materi 1",
                "category": "material",
                "planned_start_at": (base_time + timedelta(minutes=15)).isoformat(),
                "planned_duration_minutes": 45,
                "core_committee_notes": "Siapkan HDMI backup",
            },
        )
    ).json()["data"]

    # Public layer strips core_committee_notes
    pub_list = (
        await client.get(
            f"/api/v1/projects/{pid}/rundown?layer=public",
            headers=_auth(staff_acara_tok),
        )
    ).json()["data"]
    assert pub_list[0]["core_committee_notes"] is None

    # Division member CANNOT start live rundown -> 403
    bad_start = await client.post(
        f"/api/v1/projects/{pid}/rundown/sessions/{s1['id']}/start",
        headers=_auth(staff_acara_tok),
    )
    assert bad_start.status_code == 403

    # Koorlap starts s1 -> live-state shows live session -> completes s1 (faster -> negative delta)
    start_resp = await client.post(
        f"/api/v1/projects/{pid}/rundown/sessions/{s1['id']}/start",
        headers=_auth(koorlap_tok),
    )
    assert start_resp.status_code == 200
    assert start_resp.json()["data"]["status"] == "live"

    live = (
        await client.get(
            f"/api/v1/projects/{pid}/rundown/live-state",
            headers=_auth(koorlap_tok),
        )
    ).json()["data"]
    assert live["live_session"]["session_id"] == s1["id"]

    done = (
        await client.post(
            f"/api/v1/projects/{pid}/rundown/sessions/{s1['id']}/complete",
            headers=_auth(koorlap_tok),
        )
    ).json()["data"]
    assert done["status"] == "completed"
    assert done["delta_sec"] < 0  # finished faster than 15 min -> negative F1 delta

    # Koorlap shifts s2 by +15 minutes -> ScheduleChangeLog recorded
    shift = await client.post(
        f"/api/v1/projects/{pid}/rundown/sessions/{s2['id']}/shift-schedule",
        headers=_auth(koorlap_tok),
        json={"shift_minutes": 15, "apply_to_subsequent": True, "reason": "Pemateri terlambat"},
    )
    assert shift.status_code == 200

    logs = (
        await client.get(
            f"/api/v1/projects/{pid}/rundown/change-logs",
            headers=_auth(koorlap_tok),
        )
    ).json()["data"]
    assert len(logs) == 1
    assert logs[0]["shift_sec"] == 900
    assert logs[0]["reason"] == "Pemateri terlambat"

async def test_deliverable_update_division_authorization(client: AsyncClient) -> None:
    env = await _setup_project_with_team(client)

    pid = env["project_id"]
    leader_tok = env["leader"]["access_token"]
    koor_log_tok = env["koor_log"]["access_token"]
    staff_acara_tok = env["staff_acara"]["access_token"]

    div_acara_id = env["div_acara"]["id"]
    div_log_id = env["div_log"]["id"]

    # Project Leader creates deliverables for both divisions.
    acara_deliverable = (
        await client.post(
            f"/api/v1/projects/{pid}/deliverables",
            headers=_auth(leader_tok),
            json={
                "division_id": div_acara_id,
                "module_key": "rundown_coordination",
                "title": "Deliverable Acara",
            },
        )
    )
    assert acara_deliverable.status_code == 201, acara_deliverable.text
    acara_id = acara_deliverable.json()["data"]["id"]

    log_deliverable = (
        await client.post(
            f"/api/v1/projects/{pid}/deliverables",
            headers=_auth(leader_tok),
            json={
                "division_id": div_log_id,
                "module_key": "rundown_coordination",
                "title": "Deliverable Logistik",
            },
        )
    )
    assert log_deliverable.status_code == 201, log_deliverable.text
    log_id = log_deliverable.json()["data"]["id"]

    # Division Coordinator CAN update deliverable in own division.
    coordinator_own = await client.patch(
        f"/api/v1/projects/{pid}/deliverables/{log_id}",
        headers=_auth(koor_log_tok),
        json={"is_fulfilled": True},
    )
    assert coordinator_own.status_code == 200, coordinator_own.text

    # Division Coordinator CANNOT update another division's deliverable.
    coordinator_other = await client.patch(
        f"/api/v1/projects/{pid}/deliverables/{acara_id}",
        headers=_auth(koor_log_tok),
        json={"is_fulfilled": True},
    )
    assert coordinator_other.status_code == 403

    # Division Member CAN update deliverable in own division.
    member_own = await client.patch(
        f"/api/v1/projects/{pid}/deliverables/{acara_id}",
        headers=_auth(staff_acara_tok),
        json={"is_fulfilled": True},
    )
    assert member_own.status_code == 200, member_own.text

    # Division Member CANNOT update another division's deliverable.
    member_other = await client.patch(
        f"/api/v1/projects/{pid}/deliverables/{log_id}",
        headers=_auth(staff_acara_tok),
        json={"is_fulfilled": False},
    )
    assert member_other.status_code == 403

    # Project Leader CAN update deliverables across divisions.
    leader_cross_division = await client.patch(
        f"/api/v1/projects/{pid}/deliverables/{acara_id}",
        headers=_auth(leader_tok),
        json={"is_fulfilled": False},
    )
    assert leader_cross_division.status_code == 200, leader_cross_division.text
