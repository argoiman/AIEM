from fastapi import APIRouter, status
from fastapi.responses import JSONResponse

from app.core.errors import ErrorCode, error_envelope
from app.core.schemas import ok
from app.db.session import check_db_ready

router = APIRouter(prefix="/health", tags=["Health"])


@router.get("/live")
async def health_live() -> dict[str, object]:
    """Liveness probe: verifies process is alive without hitting external dependencies."""
    return ok({"status": "alive"})


@router.get("/ready")
async def health_ready() -> JSONResponse:
    """Readiness probe: checks required MySQL connectivity with lightweight SELECT 1."""
    db_ok = await check_db_ready()
    if not db_ok:
        return JSONResponse(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            content=error_envelope(
                ErrorCode.DEPENDENCY_UNAVAILABLE.value,
                "Database dependency is not ready.",
            ),
        )
    return JSONResponse(
        status_code=status.HTTP_200_OK,
        content=ok({"status": "ready", "database": "ok"}),
    )
