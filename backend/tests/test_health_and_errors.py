import json
import logging

from httpx import AsyncClient

from app.core.logging import JsonFormatter


async def test_health_live_returns_standard_envelope(client: AsyncClient) -> None:
    resp = await client.get("/health/live")
    assert resp.status_code == 200
    assert "X-Request-ID" in resp.headers
    body = resp.json()
    assert body["data"] == {"status": "alive"}
    assert body["meta"]["request_id"] == resp.headers["X-Request-ID"]
    assert body["meta"]["timestamp"].endswith("Z")


async def test_health_ready_checks_database(client: AsyncClient) -> None:
    resp = await client.get("/health/ready")
    assert resp.status_code == 200
    body = resp.json()
    assert body["data"]["status"] == "ready"
    assert body["data"]["database"] == "ok"


async def test_api_v1_info_and_custom_request_id(client: AsyncClient) -> None:
    resp = await client.get("/api/v1/info", headers={"X-Request-ID": "req-test-123"})
    assert resp.status_code == 200
    assert resp.headers["X-Request-ID"] == "req-test-123"
    body = resp.json()
    assert body["data"]["name"] == "AIEM API"
    assert body["meta"]["request_id"] == "req-test-123"


async def test_not_found_uses_standard_error_envelope(client: AsyncClient) -> None:
    resp = await client.get("/api/v1/non-existent-route")
    assert resp.status_code == 404
    body = resp.json()
    assert body["error"]["code"] == "RESOURCE_NOT_FOUND"
    assert "request_id" in body["error"]


def test_json_log_formatter_redacts_sensitive_fields() -> None:
    formatter = JsonFormatter(service="AIEM API", environment="testing")
    record = logging.LogRecord(
        name="test",
        level=logging.INFO,
        pathname=__file__,
        lineno=1,
        msg="auth_attempt",
        args=(),
        exc_info=None,
    )
    record.extra_data = {
        "password": "super-secret-password",
        "access_token": "jwt-token-value",
        "safe_field": "ok",
    }
    output = json.loads(formatter.format(record))
    assert output["password"] == "[REDACTED]"
    assert output["access_token"] == "[REDACTED]"
    assert output["safe_field"] == "ok"
