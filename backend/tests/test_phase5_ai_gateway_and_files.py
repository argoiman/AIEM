import json

import pytest
from httpx import AsyncClient

from app.integrations.ai_providers.base import (
    AIProviderAdapter,
    AIProviderError,
    AIProviderResponse,
)
from app.modules.ai.service import set_provider_overrides


class FakeSuccessAdapter(AIProviderAdapter):
    def __init__(self, provider_name: str, response_text: str) -> None:
        self.provider_name = provider_name
        self.response_text = response_text
        self.last_user_prompt = ""

    async def generate(
        self,
        *,
        system_prompt: str,
        user_prompt: str,
        expect_json: bool = False,
        timeout_seconds: int = 45,
    ) -> AIProviderResponse:
        self.last_user_prompt = user_prompt
        return AIProviderResponse(
            content=self.response_text,
            provider_name=self.provider_name,
            model_name=f"{self.provider_name}-test-model",
            latency_ms=12,
        )


class FakeFailingAdapter(AIProviderAdapter):
    def __init__(self, provider_name: str) -> None:
        self.provider_name = provider_name

    async def generate(
        self,
        *,
        system_prompt: str,
        user_prompt: str,
        expect_json: bool = False,
        timeout_seconds: int = 45,
    ) -> AIProviderResponse:
        raise AIProviderError(self.provider_name, "Simulated provider outage")


def _auth(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


async def _register(client: AsyncClient, email: str, name: str) -> dict[str, object]:
    resp = await client.post(
        "/api/v1/auth/register",
        json={"email": email, "password": "StrongPass123!", "full_name": name},
    )
    assert resp.status_code == 201, resp.text
    return resp.json()["data"]


@pytest.fixture(autouse=True)
def _reset_ai_overrides() -> None:
    yield
    set_provider_overrides(None)


async def test_ai_context_isolation_out_of_domain_and_failover(client: AsyncClient) -> None:
    leader = await _register(client, "p5_ketua@example.com", "Ketua P5")
    staff_acara = await _register(client, "p5_acara@example.com", "Staff Acara")

    pid = (
        await client.post(
            "/api/v1/projects",
            headers=_auth(leader["access_token"]),
            json={"name": "Seminar AIEM P5", "template_key": "pkkmb"},
        )
    ).json()["data"]["id"]

    divs = (
        await client.get(f"/api/v1/projects/{pid}/divisions", headers=_auth(leader["access_token"]))
    ).json()["data"]
    div_acara = next(d for d in divs if d["name"] == "Acara")

    inv = (
        await client.post(
            f"/api/v1/projects/{pid}/invitations",
            headers=_auth(leader["access_token"]),
            json={"target_role": "division_member", "division_id": div_acara["id"]},
        )
    ).json()["data"]
    await client.post(
        "/api/v1/invitations/accept",
        headers=_auth(staff_acara["access_token"]),
        json={"token": inv["token"]},
    )

    # Seed confidential finance & restricted incident data
    budget = (
        await client.post(
            f"/api/v1/projects/{pid}/budgets",
            headers=_auth(leader["access_token"]),
            json={"title": "RAB Rahasia", "budget_cap": "9000000.00"},
        )
    ).json()["data"]
    await client.post(
        f"/api/v1/projects/{pid}/budgets/{budget['id']}/items",
        headers=_auth(leader["access_token"]),
        json={"name": "Honorarium Rahasia", "quantity": 1, "unit_price": "2500000.00"},
    )
    await client.post(
        f"/api/v1/projects/{pid}/security/incidents",
        headers=_auth(leader["access_token"]),
        json={"category": "disiplin", "summary": "Insiden sensitif rahasia"},
    )

    # 1. Out-of-domain guard rejects generic chatbot questions
    oob = await client.post(
        f"/api/v1/projects/{pid}/ai/assistant/query",
        headers=_auth(staff_acara["access_token"]),
        json={"prompt": "Tolong beri resep nasi goreng spesial"},
    )
    assert oob.status_code == 400
    assert oob.json()["error"]["code"] == "AI_CONTEXT_OUT_OF_SCOPE"

    # 2. Primary (Groq) fails -> Fallback (Gemini) succeeds & excludes finance/incident for Acara!
    gemini_fake = FakeSuccessAdapter("gemini", "Ringkasan jadwal acara tersedia.")
    set_provider_overrides(
        {
            "groq": FakeFailingAdapter("groq"),
            "gemini": gemini_fake,
            "jev_ai": FakeFailingAdapter("jev_ai"),
            "openrouter": FakeFailingAdapter("openrouter"),
        }
    )
    qa = await client.post(
        f"/api/v1/projects/{pid}/ai/assistant/query",
        headers=_auth(staff_acara["access_token"]),
        json={"prompt": "Apa saja divisi aktif di proyek ini? Hubungi saya di user@test.com"},
    )
    assert qa.status_code == 200
    data = qa.json()["data"]
    assert data["provider_used"] == "gemini"
    assert data["fallback_used"] is True
    assert "finance_rab_items" not in data["context_scopes"]
    assert "restricted_incidents" not in data["context_scopes"]
    assert "Honorarium Rahasia" not in gemini_fake.last_user_prompt
    assert "Insiden sensitif" not in gemini_fake.last_user_prompt
    assert "[REDACTED_EMAIL]" in gemini_fake.last_user_prompt  # PII scrubbed!

    # 3. Both primary & fallback unavailable -> graceful 503 + core CRUD still works!
    set_provider_overrides(
        {
            "groq": FakeFailingAdapter("groq"),
            "gemini": FakeFailingAdapter("gemini"),
            "jev_ai": FakeFailingAdapter("jev_ai"),
            "openrouter": FakeFailingAdapter("openrouter"),
        }
    )
    down = await client.post(
        f"/api/v1/projects/{pid}/ai/assistant/query",
        headers=_auth(staff_acara["access_token"]),
        json={"prompt": "Berapa divisi yang aktif?"},
    )
    assert down.status_code == 503
    assert down.json()["error"]["code"] == "AI_PROVIDER_UNAVAILABLE"

    # Core CRUD remains fully operational during AI outage
    still_ok = await client.get(
        f"/api/v1/projects/{pid}/divisions",
        headers=_auth(staff_acara["access_token"]),
    )
    assert still_ok.status_code == 200


async def test_ai_blueprint_validation_and_human_in_the_loop_review(client: AsyncClient) -> None:
    leader = await _register(client, "p5_bp_ketua@example.com", "Ketua BP")
    prod = await _register(client, "p5_bp_prod@example.com", "Production")

    pid = (
        await client.post(
            "/api/v1/projects",
            headers=_auth(leader["access_token"]),
            json={"name": "Expo AI Blueprint", "template_key": "pkkmb"},
        )
    ).json()["data"]["id"]
    divs = (
        await client.get(f"/api/v1/projects/{pid}/divisions", headers=_auth(leader["access_token"]))
    ).json()["data"]
    div_prod = next(d for d in divs if "Production" in d["name"])
    inv = (
        await client.post(
            f"/api/v1/projects/{pid}/invitations",
            headers=_auth(leader["access_token"]),
            json={"target_role": "division_coordinator", "division_id": div_prod["id"]},
        )
    ).json()["data"]
    await client.post(
        "/api/v1/invitations/accept",
        headers=_auth(prod["access_token"]),
        json={"token": inv["token"]},
    )

    bp = (
        await client.post(
            f"/api/v1/projects/{pid}/blueprints",
            headers=_auth(prod["access_token"]),
            json={"name": "Hall A", "room_width": "20.00", "room_height": "12.00"},
        )
    ).json()["data"]

    # AI returns out-of-bounds blueprint -> backend deterministic validator rejects it!
    invalid_json = json.dumps(
        {
            "room": {"width": 20, "height": 12},
            "elements": [
                {
                    "element_id": "stage-1",
                    "type": "stage",
                    "label": "Panggung",
                    "x": 19,
                    "y": 1,
                    "width": 5,
                    "height": 3,
                    "quantity": 1,
                }
            ],
        }
    )
    set_provider_overrides(
        {
            "groq": FakeFailingAdapter("groq"),
            "gemini": FakeFailingAdapter("gemini"),
            "jev_ai": FakeSuccessAdapter("jev_ai", invalid_json),
            "openrouter": FakeFailingAdapter("openrouter"),
        }
    )
    bad_gen = await client.post(
        f"/api/v1/projects/{pid}/ai/blueprints/{bp['id']}/generate",
        headers=_auth(prod["access_token"]),
        json={"room_width": 20, "room_height": 12, "requirements": "Buat panggung utama"},
    )
    assert bad_gen.status_code == 422
    assert bad_gen.json()["error"]["code"] == "AI_OUTPUT_INVALID"

    # Valid AI blueprint -> saved as needs_review (Human-in-the-Loop) -> Production approves
    valid_json = json.dumps(
        {
            "room": {"width": 20, "height": 12},
            "elements": [
                {
                    "element_id": "stage-1",
                    "type": "stage",
                    "label": "Panggung Utama",
                    "x": 2,
                    "y": 1,
                    "width": 8,
                    "height": 3,
                    "quantity": 1,
                }
            ],
        }
    )
    set_provider_overrides(
        {
            "groq": FakeFailingAdapter("groq"),
            "gemini": FakeFailingAdapter("gemini"),
            "jev_ai": FakeSuccessAdapter("jev_ai", valid_json),
            "openrouter": FakeFailingAdapter("openrouter"),
        }
    )
    ok_gen = await client.post(
        f"/api/v1/projects/{pid}/ai/blueprints/{bp['id']}/generate",
        headers=_auth(prod["access_token"]),
        json={"room_width": 20, "room_height": 12, "requirements": "Buat panggung utama"},
    )
    assert ok_gen.status_code == 200
    job = ok_gen.json()["data"]
    assert job["status"] == "needs_review"

    rev = await client.post(
        f"/api/v1/projects/{pid}/ai/jobs/{job['job_id']}/review",
        headers=_auth(prod["access_token"]),
        json={"decision": "approve", "reviewer_notes": "Layout sudah sesuai."},
    )
    assert rev.status_code == 200
    assert rev.json()["data"]["status"] == "approved"


async def test_private_file_upload_spoofing_rejection_and_cross_project_isolation(
    client: AsyncClient,
) -> None:
    user_a = await _register(client, "p5_file_a@example.com", "File User A")
    user_b = await _register(client, "p5_file_b@example.com", "File User B")

    pid_a = (
        await client.post(
            "/api/v1/projects",
            headers=_auth(user_a["access_token"]),
            json={"name": "Project File A", "template_key": "custom"},
        )
    ).json()["data"]["id"]

    # 1. Spoofed PDF (invalid magic bytes) rejected with 400 UNSUPPORTED_FILE_TYPE
    spoof = await client.post(
        f"/api/v1/projects/{pid_a}/files/upload",
        headers=_auth(user_a["access_token"]),
        files={"file": ("malware.pdf", b"MZ-NOT-A-PDF", "application/pdf")},
    )
    assert spoof.status_code == 400
    assert spoof.json()["error"]["code"] == "UNSUPPORTED_FILE_TYPE"

    # 2. Valid PDF uploaded & downloaded by Project A member
    up = await client.post(
        f"/api/v1/projects/{pid_a}/files/upload",
        headers=_auth(user_a["access_token"]),
        files={"file": ("proposal.pdf", b"%PDF-1.4\nhello", "application/pdf")},
    )
    assert up.status_code == 201
    file_id = up.json()["data"]["id"]

    dl_ok = await client.get(
        f"/api/v1/projects/{pid_a}/files/{file_id}/download",
        headers=_auth(user_a["access_token"]),
    )
    assert dl_ok.status_code == 200
    assert dl_ok.content == b"%PDF-1.4\nhello"
    assert dl_ok.headers["Cache-Control"] == "private, no-store"

    # 3. Cross-project IDOR: User B cannot download Project A's private file -> 403
    dl_idor = await client.get(
        f"/api/v1/projects/{pid_a}/files/{file_id}/download",
        headers=_auth(user_b["access_token"]),
    )
    assert dl_idor.status_code == 403
