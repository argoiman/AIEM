import uuid
from datetime import datetime

from fastapi import APIRouter, Depends, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import (
    AuthenticatedPrincipal,
    ProjectContext,
    get_current_principal,
    get_project_context,
    require_permission,
)
from app.core.errors import AppError, ErrorCode
from app.core.permissions import Permission
from app.core.schemas import ok
from app.db.session import get_db
from app.modules.evaluations import service
from app.modules.evaluations.models import ProjectEvaluation, ProjectLineage
from app.modules.projects.schemas import ProjectOut

router = APIRouter(tags=["Evaluations & Lineage (v1.1)"])


class CreateFromPreviousRequest(BaseModel):
    source_project_id: uuid.UUID
    name: str = Field(min_length=3, max_length=200)
    event_date: datetime | None = None
    copy_tasks: bool = True
    copy_rundown: bool = True


@router.post("/projects/{project_id}/evaluation/compute")
async def compute_evaluation(
    ctx: ProjectContext = Depends(require_permission(Permission.PROJECT_MANAGE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    ev = await service.compute_project_evaluation(
        db, project_id=ctx.project.id, actor_user_id=ctx.user.id
    )
    return ok(
        {
            "id": str(ev.id),
            "project_id": str(ev.project_id),
            "metrics": ev.metrics_json,
            "rule_based_findings": ev.rule_based_findings_json,
            "ai_narrative": ev.ai_narrative,
            "review_status": ev.review_status,
        }
    )


@router.get("/projects/{project_id}/evaluation")
async def get_evaluation(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    ev = await db.scalar(
        select(ProjectEvaluation).where(ProjectEvaluation.project_id == ctx.project.id)
    )
    if ev is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Snapshot evaluasi proyek belum dibuat.",
            status_code=404,
        )
    return ok(
        {
            "id": str(ev.id),
            "project_id": str(ev.project_id),
            "metrics": ev.metrics_json,
            "rule_based_findings": ev.rule_based_findings_json,
            "ai_narrative": ev.ai_narrative,
            "review_status": ev.review_status,
        }
    )


@router.post("/projects/from-previous", status_code=status.HTTP_201_CREATED)
async def create_from_previous(
    body: CreateFromPreviousRequest,
    principal: AuthenticatedPrincipal = Depends(get_current_principal),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    proj = await service.create_project_from_previous(
        db,
        actor_user_id=principal.user.id,
        source_project_id=body.source_project_id,
        new_name=body.name,
        new_event_date=body.event_date,
        copy_tasks=body.copy_tasks,
        copy_rundown=body.copy_rundown,
    )
    return ok(ProjectOut.model_validate(proj).model_dump(mode="json"))


@router.get("/projects/{project_id}/lessons-from-previous")
async def get_lessons_from_previous(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    lineage = await db.scalar(
        select(ProjectLineage).where(ProjectLineage.project_id == ctx.project.id)
    )
    if lineage is None:
        return ok({"has_previous_event": False, "findings": []})
    src_eval = await db.scalar(
        select(ProjectEvaluation).where(ProjectEvaluation.project_id == lineage.source_project_id)
    )
    return ok(
        {
            "has_previous_event": True,
            "source_project_id": str(lineage.source_project_id),
            "copied_components": lineage.copied_components_json,
            "findings": src_eval.rule_based_findings_json if src_eval else [],
        }
    )
