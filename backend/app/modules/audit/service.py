import uuid
from typing import Any

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.logging import request_id_ctx
from app.modules.audit.models import AuditLog


def record_audit(
    db: AsyncSession,
    *,
    actor_user_id: uuid.UUID,
    action: str,
    resource_type: str,
    resource_id: str | uuid.UUID | None = None,
    project_id: uuid.UUID | None = None,
    summary: dict[str, Any] | None = None,
    simulated_role: str | None = None,
    source: str = "api",
    result: str = "success",
) -> AuditLog:
    """Append an immutable audit log entry within the caller's DB transaction."""
    entry = AuditLog(
        project_id=project_id,
        actor_user_id=actor_user_id,
        simulated_role=simulated_role,
        action=action,
        resource_type=resource_type,
        resource_id=str(resource_id) if resource_id is not None else None,
        summary_json=summary or {},
        request_id=request_id_ctx.get(),
        source=source,
        result=result,
    )
    db.add(entry)
    return entry
