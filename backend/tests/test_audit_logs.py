
from httpx import AsyncClient


def _auth(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


async def _register(
    client: AsyncClient,
    email: str,
    name: str,
) -> dict[str, object]:
    response = await client.post(
        "/api/v1/auth/register",
        json={
            "email": email,
            "password": "StrongPass123!",
            "full_name": name,
        },
    )
    assert response.status_code == 201, response.text
    return response.json()["data"]


async def test_audit_log_filter_pagination_and_access_control(
    client: AsyncClient,
) -> None:
    leader = await _register(
        client,
        "audit_leader@example.com",
        "Audit Leader",
    )
    member = await _register(
        client,
        "audit_member@example.com",
        "Audit Member",
    )

    project_response = await client.post(
        "/api/v1/projects",
        headers=_auth(leader["access_token"]),
        json={
            "name": "Audit Test Project",
            "template_key": "seminar_workshop",
        },
    )
    assert project_response.status_code == 201, project_response.text
    project_id = project_response.json()["data"]["id"]

    # Create an auditable action.
    export_response = await client.post(
        f"/api/v1/projects/{project_id}/exports",
        headers=_auth(leader["access_token"]),
        json={"export_format": "json"},
    )
    assert export_response.status_code == 201, export_response.text

    # Leader can read the audit log.
    logs_response = await client.get(
        f"/api/v1/projects/{project_id}/audit-logs",
        headers=_auth(leader["access_token"]),
    )
    assert logs_response.status_code == 200, logs_response.text

    logs_data = logs_response.json()
    assert logs_data["meta"]["total"] >= 1
    assert logs_data["meta"]["page"] == 1
    assert logs_data["meta"]["page_size"] == 20

    export_logs = [
        item
        for item in logs_data["data"]
        if item["action"] == "project.export"
    ]
    assert len(export_logs) == 1
    assert export_logs[0]["actor_name"] == "Audit Leader"
    assert export_logs[0]["resource_type"] == "project_export"

    # Action filter works.
    filtered = await client.get(
        f"/api/v1/projects/{project_id}/audit-logs",
        params={"action": "project.export"},
        headers=_auth(leader["access_token"]),
    )
    assert filtered.status_code == 200
    assert all(
        item["action"] == "project.export"
        for item in filtered.json()["data"]
    )

    # Ordinary division member must not read project-wide audit history.
    divisions = await client.get(
        f"/api/v1/projects/{project_id}/divisions",
        headers=_auth(leader["access_token"]),
    )
    assert divisions.status_code == 200
    division_id = divisions.json()["data"][0]["id"]

    invitation = await client.post(
        f"/api/v1/projects/{project_id}/invitations",
        headers=_auth(leader["access_token"]),
        json={
            "target_role": "division_member",
            "division_id": division_id,
        },
    )
    assert invitation.status_code == 201, invitation.text

    accepted = await client.post(
        "/api/v1/invitations/accept",
        headers=_auth(member["access_token"]),
        json={"token": invitation.json()["data"]["token"]},
    )
    assert accepted.status_code == 201, accepted.text

    denied = await client.get(
        f"/api/v1/projects/{project_id}/audit-logs",
        headers=_auth(member["access_token"]),
    )
    assert denied.status_code == 403
    assert denied.json()["error"]["code"] == "PERMISSION_DENIED"
