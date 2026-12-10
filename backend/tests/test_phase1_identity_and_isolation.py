
from httpx import AsyncClient


def _auth(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


async def _register(
    client: AsyncClient,
    email: str,
    full_name: str,
    password: str = "StrongPass123!",
) -> dict[str, object]:
    resp = await client.post(
        "/api/v1/auth/register",
        json={"email": email, "password": password, "full_name": full_name},
    )
    assert resp.status_code == 201, resp.text
    return resp.json()["data"]


async def test_auth_lifecycle_refresh_rotation_and_reuse_detection(client: AsyncClient) -> None:
    reg = await _register(client, "raka@example.com", "Raka Ketua")
    access1 = reg["access_token"]
    refresh1 = reg["refresh_token"]

    me = await client.get("/api/v1/auth/me", headers=_auth(access1))
    assert me.status_code == 200
    assert me.json()["data"]["user"]["email"] == "raka@example.com"

    # Rotate refresh token
    ref = await client.post("/api/v1/auth/refresh", json={"refresh_token": refresh1})
    assert ref.status_code == 200
    access2 = ref.json()["data"]["access_token"]
    refresh2 = ref.json()["data"]["refresh_token"]
    assert refresh2 != refresh1

    # Replay old rotated refresh token -> reuse detection revokes entire token family!
    replay = await client.post("/api/v1/auth/refresh", json={"refresh_token": refresh1})
    assert replay.status_code == 401

    # New access2/refresh2 from the compromised family must now also be revoked
    after_revoke = await client.get("/api/v1/auth/me", headers=_auth(access2))
    assert after_revoke.status_code == 401
    after_ref = await client.post("/api/v1/auth/refresh", json={"refresh_token": refresh2})
    assert after_ref.status_code == 401


async def test_cross_project_idor_and_role_per_project_isolation(client: AsyncClient) -> None:
    user_a = await _register(client, "leader_a@example.com", "Leader A")
    user_b = await _register(client, "leader_b@example.com", "Leader B")

    # User A creates Project A from seminar_workshop template (5 divisions)
    p_a_resp = await client.post(
        "/api/v1/projects",
        headers=_auth(user_a["access_token"]),
        json={"name": "Seminar Nasional A", "template_key": "seminar_workshop"},
    )
    assert p_a_resp.status_code == 201
    proj_a_id = p_a_resp.json()["data"]["id"]

    # User B creates Project B from competition_expo template (6 divisions)
    p_b_resp = await client.post(
        "/api/v1/projects",
        headers=_auth(user_b["access_token"]),
        json={"name": "Expo Kampus B", "template_key": "competition_expo"},
    )
    assert p_b_resp.status_code == 201
    proj_b_id = p_b_resp.json()["data"]["id"]

    # Cross-project IDOR: User A tries to read Project B knowing its exact UUID -> 403
    idor = await client.get(f"/api/v1/projects/{proj_b_id}", headers=_auth(user_a["access_token"]))
    assert idor.status_code == 403
    assert idor.json()["error"]["code"] == "PROJECT_ACCESS_DENIED"

    # Cross-project IDOR on divisions -> 403
    idor_div = await client.get(
        f"/api/v1/projects/{proj_b_id}/divisions",
        headers=_auth(user_a["access_token"]),
    )
    assert idor_div.status_code == 403

    # Invite User B (who is project_leader in Project B) as division_member in Project A
    divs_a = (
        await client.get(
            f"/api/v1/projects/{proj_a_id}/divisions",
            headers=_auth(user_a["access_token"]),
        )
    ).json()["data"]
    assert len(divs_a) == 5
    acara_div_id = divs_a[2]["id"]

    inv_resp = await client.post(
        f"/api/v1/projects/{proj_a_id}/invitations",
        headers=_auth(user_a["access_token"]),
        json={"target_role": "division_member", "division_id": acara_div_id},
    )
    assert inv_resp.status_code == 201
    inv_token = inv_resp.json()["data"]["token"]

    accept_resp = await client.post(
        "/api/v1/invitations/accept",
        headers=_auth(user_b["access_token"]),
        json={"token": inv_token},
    )
    assert accept_resp.status_code == 201
    assert accept_resp.json()["data"]["role"] == "division_member"

    # Project Switcher shows User B has 2 projects with DIFFERENT roles
    switcher = (
        await client.get("/api/v1/projects", headers=_auth(user_b["access_token"]))
    ).json()["data"]
    roles_by_project = {item["project"]["id"]: item["my_role"] for item in switcher}
    assert roles_by_project[proj_b_id] == "project_leader"
    assert roles_by_project[proj_a_id] == "division_member"

    # User B must NOT inherit project_leader permissions in Project A
    forbidden_patch = await client.patch(
        f"/api/v1/projects/{proj_a_id}",
        headers=_auth(user_b["access_token"]),
        json={"name": "Hijacked Name"},
    )
    assert forbidden_patch.status_code == 403
    assert forbidden_patch.json()["error"]["code"] == "PERMISSION_DENIED"


async def test_hierarchical_invitations_and_one_time_use(client: AsyncClient) -> None:
    leader = await _register(client, "ketua@example.com", "Ketua")
    coord = await _register(client, "koor@example.com", "Koordinator Acara")
    member = await _register(client, "staff@example.com", "Staf Acara")
    stranger = await _register(client, "stranger@example.com", "Stranger")

    proj_id = (
        await client.post(
            "/api/v1/projects",
            headers=_auth(leader["access_token"]),
            json={"name": "PKKMB 2026", "template_key": "pkkmb"},
        )
    ).json()["data"]["id"]

    divs = (
        await client.get(
            f"/api/v1/projects/{proj_id}/divisions",
            headers=_auth(leader["access_token"]),
        )
    ).json()["data"]
    div1_id = divs[0]["id"]
    div2_id = divs[1]["id"]

    # Leader invites Coordinator to div1
    inv_coord = (
        await client.post(
            f"/api/v1/projects/{proj_id}/invitations",
            headers=_auth(leader["access_token"]),
            json={"target_role": "division_coordinator", "division_id": div1_id},
        )
    ).json()["data"]

    # Preview must return invitation details without consuming the token.
    preview_resp = await client.get(
        f"/api/v1/invitations/{inv_coord['token']}/preview"
    )
    assert preview_resp.status_code == 200, preview_resp.text

    preview_data = preview_resp.json()["data"]
    assert preview_data["project_id"] == proj_id
    assert preview_data["project_name"] == "PKKMB 2026"
    assert preview_data["division_id"] == div1_id
    assert preview_data["division_name"] == divs[0]["name"]
    assert preview_data["target_role"] == "division_coordinator"
    assert "expires_at" in preview_data

    # Accept after preview: proves preview did not consume the token.
    accept_coord = await client.post(
        "/api/v1/invitations/accept",
        headers=_auth(coord["access_token"]),
        json={"token": inv_coord["token"]},
    )
    assert accept_coord.status_code == 201, accept_coord.text

    # Reusing the same token must fail with 409 INVITATION_ALREADY_USED
    reuse = await client.post(
        "/api/v1/invitations/accept",
        headers=_auth(stranger["access_token"]),
        json={"token": inv_coord["token"]},
    )
    assert reuse.status_code == 409
    assert reuse.json()["error"]["code"] == "INVITATION_ALREADY_USED"

    # Preview of an already-used invitation must also be rejected.
    preview_used = await client.get(
        f"/api/v1/invitations/{inv_coord['token']}/preview"
    )
    assert preview_used.status_code == 409
    assert preview_used.json()["error"]["code"] == "INVITATION_ALREADY_USED"

    # Coordinator CANNOT invite another coordinator
    bad_role = await client.post(
        f"/api/v1/projects/{proj_id}/invitations",
        headers=_auth(coord["access_token"]),
        json={"target_role": "division_coordinator", "division_id": div1_id},
    )
    assert bad_role.status_code == 403

    # Coordinator CANNOT invite member to div2 (another division)
    bad_div = await client.post(
        f"/api/v1/projects/{proj_id}/invitations",
        headers=_auth(coord["access_token"]),
        json={"target_role": "division_member", "division_id": div2_id},
    )
    assert bad_div.status_code == 403

    # Coordinator CAN invite division_member to own div1
    inv_mem = (
        await client.post(
            f"/api/v1/projects/{proj_id}/invitations",
            headers=_auth(coord["access_token"]),
            json={"target_role": "division_member", "division_id": div1_id},
        )
    ).json()["data"]
    assert (
        await client.post(
            "/api/v1/invitations/accept",
            headers=_auth(member["access_token"]),
            json={"token": inv_mem["token"]},
        )
    ).status_code == 201

    # Division Member CANNOT create invitations
    mem_inv = await client.post(
        f"/api/v1/projects/{proj_id}/invitations",
        headers=_auth(member["access_token"]),
        json={"target_role": "division_member", "division_id": div1_id},
    )
    assert mem_inv.status_code == 403


async def test_mid_project_division_restructuring_v11(client: AsyncClient) -> None:
    leader = await _register(client, "ketua_restruct@example.com", "Ketua Restruct")
    staff = await _register(client, "staff_prod@example.com", "Staff Production")

    proj_id = (
        await client.post(
            "/api/v1/projects",
            headers=_auth(leader["access_token"]),
            json={"name": "Seminar Dinamis", "template_key": "pkkmb"},
        )
    ).json()["data"]["id"]

    divs = (
        await client.get(
            f"/api/v1/projects/{proj_id}/divisions",
            headers=_auth(leader["access_token"]),
        )
    ).json()["data"]
    acara = next(d for d in divs if d["name"] == "Acara")
    prod = next(d for d in divs if d["name"] == "Production & Stage Management")

    # Add staff to Production
    inv = (
        await client.post(
            f"/api/v1/projects/{proj_id}/invitations",
            headers=_auth(leader["access_token"]),
            json={"target_role": "division_member", "division_id": prod["id"]},
        )
    ).json()["data"]
    assert (
        await client.post(
            "/api/v1/invitations/accept",
            headers=_auth(staff["access_token"]),
            json={"token": inv["token"]},
        )
    ).status_code == 201

    # Merge Production into Acara (README US-04b)
    merge_resp = await client.post(
        f"/api/v1/projects/{proj_id}/divisions/{prod['id']}/merge",
        headers=_auth(leader["access_token"]),
        json={"target_division_id": acara["id"]},
    )
    assert merge_resp.status_code == 200
    merged = merge_resp.json()["data"]
    assert "blueprint_2d" in merged["enabled_modules"]
    assert "produksi" in merged["function_tags"]

    # Staff is now automatically in Acara and sees blueprint_2d module!
    my_ctx = (
        await client.get(
            f"/api/v1/projects/{proj_id}/my-context",
            headers=_auth(staff["access_token"]),
        )
    ).json()["data"]
    assert my_ctx["division_id"] == acara["id"]
    assert "blueprint_2d" in my_ctx["enabled_modules"]

    # Structure logs recorded the merge
    logs = (
        await client.get(
            f"/api/v1/projects/{proj_id}/divisions/structure-logs",
            headers=_auth(leader["access_token"]),
        )
    ).json()["data"]
    assert any(log["operation"] == "merge" for log in logs)
