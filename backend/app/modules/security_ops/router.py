import uuid
from datetime import UTC, datetime

from fastapi import APIRouter, Depends, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext, get_project_context, require_permission
from app.core.errors import AppError, ErrorCode
from app.core.permissions import ModuleKey, Permission, ProjectRole
from app.core.schemas import ok
from app.db.session import get_db
from app.modules.audit.service import record_audit
from app.modules.security_ops.models import EmergencyBroadcast, IncidentReport, SecurityRule

router = APIRouter(prefix="/projects/{project_id}/security", tags=["Security & Emergency"])


def _can_manage_security(ctx: ProjectContext) -> bool:
    return (
        ctx.role == ProjectRole.PROJECT_LEADER
        or ModuleKey.SECURITY_EMERGENCY in ctx.enabled_modules
    )


class CreateRuleRequest(BaseModel):
    title: str = Field(min_length=2, max_length=200)
    content: str = Field(min_length=5)


class CreateIncidentRequest(BaseModel):
    category: str = Field(min_length=2, max_length=64)
    location: str | None = Field(default=None, max_length=200)
    summary: str = Field(min_length=5)
    action_taken: str | None = None


class CreateEmergencyBroadcastRequest(BaseModel):
    title: str = Field(min_length=2, max_length=200)
    message: str = Field(min_length=5)
    scope: str = Field(default="all_committee", max_length=64)


@router.get("/rules")
async def list_rules(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    stmt = select(SecurityRule).where(SecurityRule.project_id == ctx.project.id)
    if not _can_manage_security(ctx):
        stmt = stmt.where(SecurityRule.status == "approved")
    rows = (await db.scalars(stmt.order_by(SecurityRule.created_at.desc()))).all()
    return ok(
        [
            {"id": str(r.id), "title": r.title, "content": r.content, "status": r.status}
            for r in rows
        ]
    )


@router.post("/rules", status_code=status.HTTP_201_CREATED)
async def create_rule(
    body: CreateRuleRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    if not _can_manage_security(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Hanya Divisi Keamanan atau Ketua yang dapat membuat tata tertib.",
            status_code=403,
        )
    rule = SecurityRule(
        project_id=ctx.project.id,
        title=body.title.strip(),
        content=body.content,
        status="draft",
        created_by=ctx.user.id,
    )
    db.add(rule)
    await db.commit()
    await db.refresh(rule)
    return ok({"id": str(rule.id), "title": rule.title, "status": rule.status})


@router.post("/rules/{rule_id}/approve")
async def approve_rule(
    rule_id: uuid.UUID,
    ctx: ProjectContext = Depends(require_permission(Permission.DOCUMENT_APPROVE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    rule = await db.scalar(
        select(SecurityRule).where(
            SecurityRule.id == rule_id,
            SecurityRule.project_id == ctx.project.id,
        )
    )
    if rule is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Tata tertib tidak ditemukan.",
            status_code=404,
        )
    rule.status = "approved"
    rule.approved_by = ctx.user.id
    rule.approved_at = datetime.now(UTC)
    await db.commit()
    return ok({"id": str(rule.id), "status": rule.status})


@router.get("/incidents")
async def list_incidents(
    ctx: ProjectContext = Depends(require_permission(Permission.INCIDENT_READ_RESTRICTED)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    """RESTRICTED: Only Keamanan, Ketua, and Koorlap. Read access is audited."""
    rows = (
        await db.scalars(
            select(IncidentReport)
            .where(IncidentReport.project_id == ctx.project.id)
            .order_by(IncidentReport.occurred_at.desc())
        )
    ).all()
    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="incident.read_restricted",
        resource_type="incident_report",
        summary={"count": len(rows)},
    )
    await db.commit()
    return ok(
        [
            {
                "id": str(i.id),
                "category": i.category,
                "location": i.location,
                "summary": i.summary,
                "action_taken": i.action_taken,
                "follow_up_status": i.follow_up_status,
                "occurred_at": i.occurred_at.isoformat(),
            }
            for i in rows
        ]
    )


@router.post("/incidents", status_code=status.HTTP_201_CREATED)
async def create_incident(
    body: CreateIncidentRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.INCIDENT_READ_RESTRICTED)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    inc = IncidentReport(
        project_id=ctx.project.id,
        category=body.category.strip(),
        location=body.location,
        summary=body.summary,
        action_taken=body.action_taken,
        reported_by=ctx.user.id,
    )
    db.add(inc)
    await db.flush()
    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="incident.create",
        resource_type="incident_report",
        resource_id=inc.id,
    )
    await db.commit()
    await db.refresh(inc)
    return ok(
        {"id": str(inc.id), "category": inc.category, "follow_up_status": inc.follow_up_status}
    )


@router.get("/emergency-broadcasts")
async def list_emergency_broadcasts(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    rows = (
        await db.scalars(
            select(EmergencyBroadcast)
            .where(EmergencyBroadcast.project_id == ctx.project.id)
            .order_by(EmergencyBroadcast.created_at.desc())
        )
    ).all()
    return ok(
        [
            {
                "id": str(b.id),
                "title": b.title,
                "message": b.message,
                "scope": b.scope,
                "is_active": b.is_active,
                "created_at": b.created_at.isoformat(),
            }
            for b in rows
        ]
    )


@router.post("/emergency-broadcasts", status_code=status.HTTP_201_CREATED)
async def send_emergency_broadcast(
    body: CreateEmergencyBroadcastRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    b = EmergencyBroadcast(
        project_id=ctx.project.id,
        title=body.title.strip(),
        message=body.message,
        scope=body.scope,
        is_active=True,
        sent_by=ctx.user.id,
    )
    db.add(b)
    await db.flush()
    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="emergency.broadcast",
        resource_type="emergency_broadcast",
        resource_id=b.id,
    )
    await db.commit()
    await db.refresh(b)
    return ok({"id": str(b.id), "title": b.title, "is_active": b.is_active})


@router.post("/emergency-broadcasts/{broadcast_id}/resolve")
async def resolve_emergency_broadcast(
    broadcast_id: uuid.UUID,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    if not _can_manage_security(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Hanya Ketua atau anggota modul Keamanan yang dapat menyelesaikan siaran darurat.",
            status_code=403,
        )

    broadcast = await db.scalar(
        select(EmergencyBroadcast).where(
            EmergencyBroadcast.id == broadcast_id,
            EmergencyBroadcast.project_id == ctx.project.id,
        )
    )
    if broadcast is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Siaran darurat tidak ditemukan.",
            status_code=404,
        )

    # Idempotent: klik berulang tidak mengubah siapa yang pertama menyelesaikan.
    if not broadcast.is_active:
        return ok({
            "id": str(broadcast.id),
            "is_active": False,
            "resolved_by": str(broadcast.resolved_by) if broadcast.resolved_by else None,
            "resolved_at": broadcast.resolved_at.isoformat() if broadcast.resolved_at else None,
        })

    now = datetime.now(UTC)
    broadcast.is_active = False
    broadcast.resolved_by = ctx.user.id
    broadcast.resolved_at = now

    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="emergency.resolve",
        resource_type="emergency_broadcast",
        resource_id=broadcast.id,
    )

    await db.commit()
    await db.refresh(broadcast)

    return ok({
        "id": str(broadcast.id),
        "is_active": broadcast.is_active,
        "resolved_by": str(broadcast.resolved_by) if broadcast.resolved_by else None,
        "resolved_at": broadcast.resolved_at.isoformat() if broadcast.resolved_at else None,
    })
