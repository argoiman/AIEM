import uuid

from fastapi import APIRouter, Depends, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext, get_project_context, require_permission
from app.core.permissions import Permission, ProjectRole
from app.core.schemas import ok
from app.db.session import get_db
from app.modules.audit.models import Certificate, ProjectExport
from app.modules.audit.service import record_audit

router = APIRouter(prefix="/projects/{project_id}", tags=["Certificates & Exports"])


class CreateCertificateRequest(BaseModel):
    recipient_user_id: uuid.UUID
    title: str = Field(min_length=2, max_length=200)
    file_object_id: uuid.UUID | None = None


class RequestExportPayload(BaseModel):
    export_format: str = Field(default="json", pattern="^(json|xlsx|zip)$")


@router.get("/certificates")
async def list_certificates(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    stmt = select(Certificate).where(Certificate.project_id == ctx.project.id)
    if ctx.role != ProjectRole.PROJECT_LEADER:
        stmt = stmt.where(Certificate.recipient_user_id == ctx.user.id)
    rows = (await db.scalars(stmt.order_by(Certificate.created_at.desc()))).all()
    return ok(
        [
            {
                "id": str(c.id),
                "recipient_user_id": str(c.recipient_user_id),
                "title": c.title,
                "file_object_id": str(c.file_object_id) if c.file_object_id else None,
                "status": c.status,
                "created_at": c.created_at.isoformat(),
            }
            for c in rows
        ]
    )


@router.post("/certificates", status_code=status.HTTP_201_CREATED)
async def issue_certificate(
    body: CreateCertificateRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.PROJECT_MANAGE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    cert = Certificate(
        project_id=ctx.project.id,
        recipient_user_id=body.recipient_user_id,
        title=body.title.strip(),
        file_object_id=body.file_object_id,
        status="issued",
        uploaded_by=ctx.user.id,
    )
    db.add(cert)
    await db.flush()
    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="certificate.issue",
        resource_type="certificate",
        resource_id=cert.id,
    )
    await db.commit()
    await db.refresh(cert)
    return ok({"id": str(cert.id), "title": cert.title, "status": cert.status})


@router.get("/exports")
async def list_exports(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    stmt = select(ProjectExport).where(
        ProjectExport.project_id == ctx.project.id,
        ProjectExport.requested_by == ctx.user.id,
    )
    rows = (await db.scalars(stmt.order_by(ProjectExport.created_at.desc()))).all()
    return ok(
        [
            {
                "id": str(e.id),
                "export_format": e.export_format,
                "included_scopes": e.included_scopes_json,
                "status": e.status,
                "created_at": e.created_at.isoformat(),
            }
            for e in rows
        ]
    )


@router.post("/exports", status_code=status.HTTP_201_CREATED)
async def create_project_export(
    body: RequestExportPayload,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    """Permission-filtered export: includes only domains requester is authorized to read."""
    scopes = ["project_overview", "divisions", "tasks", "rundown_public", "certificates_own"]
    if Permission.FINANCE_READ in ctx.permissions:
        scopes.append("finance_rab_and_cashbook")
    if Permission.INCIDENT_READ_RESTRICTED in ctx.permissions:
        scopes.append("restricted_incidents")

    exp = ProjectExport(
        project_id=ctx.project.id,
        requested_by=ctx.user.id,
        export_format=body.export_format,
        included_scopes_json=scopes,
        status="ready",
    )
    db.add(exp)
    await db.flush()
    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="project.export",
        resource_type="project_export",
        resource_id=exp.id,
        summary={"scopes": scopes, "format": body.export_format},
    )
    await db.commit()
    await db.refresh(exp)
    return ok(
        {
            "id": str(exp.id),
            "export_format": exp.export_format,
            "included_scopes": exp.included_scopes_json,
            "status": exp.status,
        }
    )
