import uuid
from datetime import UTC, datetime

from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext, get_project_context
from app.core.errors import AppError, ErrorCode
from app.core.schemas import ok
from app.db.session import get_db
from app.modules.ai import service
from app.modules.ai.models import AIJob, AIUsageQuota
from app.modules.ai.registry import OPERATION_REGISTRY

router = APIRouter(prefix="/projects/{project_id}/ai", tags=["AI Gateway (v1.1)"])


class AIQueryRequest(BaseModel):
    prompt: str = Field(min_length=2, max_length=2000)


class AIBlueprintGenerateRequest(BaseModel):
    room_width: float = Field(gt=0)
    room_height: float = Field(gt=0)
    requirements: str = Field(min_length=2, max_length=2000)


class AIReviewRequest(BaseModel):
    decision: str = Field(pattern="^(approve|reject)$")
    reviewer_notes: str | None = Field(default=None, max_length=1000)


def _job_out(job: AIJob) -> dict[str, object]:
    return {
        "job_id": str(job.id),
        "operation_key": job.operation_key,
        "status": job.status,
        "provider_used": job.provider_used,
        "model_used": job.model_used,
        "fallback_used": job.fallback_used,
        "latency_ms": job.latency_ms,
        "context_scopes": job.context_meta_json.get("included_scopes", []),
        "output": job.output_json,
        "reviewed_at": job.reviewed_at.isoformat() if job.reviewed_at else None,
        "reviewer_notes": job.reviewer_notes,
    }


@router.post("/assistant/query")
async def assistant_query(
    body: AIQueryRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    job = await service.execute_ai_operation(
        db, ctx=ctx, operation_key="assistant.project_qa", user_input=body.prompt
    )
    return ok(_job_out(job))


@router.post("/blueprints/{blueprint_id}/generate")
async def generate_blueprint(
    blueprint_id: uuid.UUID,
    body: AIBlueprintGenerateRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    job = await service.execute_ai_operation(
        db,
        ctx=ctx,
        operation_key="blueprint.generate",
        user_input=body.requirements,
        extra_params={"room_width": body.room_width, "room_height": body.room_height},
        source_resource_type="blueprint_layout",
        source_resource_id=blueprint_id,
    )
    return ok(_job_out(job))


@router.post("/budget/suggestions")
async def budget_suggestions(
    body: AIQueryRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    job = await service.execute_ai_operation(
        db, ctx=ctx, operation_key="finance.budget_suggestion", user_input=body.prompt
    )
    return ok(_job_out(job))


@router.post("/medical/first-aid-suggestions")
async def medical_suggestions(
    body: AIQueryRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    job = await service.execute_ai_operation(
        db, ctx=ctx, operation_key="medical.first_aid_suggestion", user_input=body.prompt
    )
    return ok(_job_out(job))


@router.post("/pubdok/copy-draft")
async def pubdok_copy_draft(
    body: AIQueryRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    job = await service.execute_ai_operation(
        db, ctx=ctx, operation_key="pubdok.copy_draft", user_input=body.prompt
    )
    return ok(_job_out(job))


@router.post("/evaluation/narrative")
async def evaluation_narrative(
    body: AIQueryRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    job = await service.execute_ai_operation(
        db, ctx=ctx, operation_key="project.evaluation_narrative", user_input=body.prompt
    )
    return ok(_job_out(job))


@router.get("/jobs/{job_id}")
async def get_ai_job(
    job_id: uuid.UUID,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    job = await db.scalar(
        select(AIJob).where(AIJob.id == job_id, AIJob.project_id == ctx.project.id)
    )
    if job is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="AI job tidak ditemukan.",
            status_code=404,
        )
    return ok(_job_out(job))


@router.post("/jobs/{job_id}/review")
async def review_ai_job(
    job_id: uuid.UUID,
    body: AIReviewRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    job = await service.review_ai_job(
        db,
        ctx=ctx,
        job_id=job_id,
        decision=body.decision,
        reviewer_notes=body.reviewer_notes,
    )
    return ok(_job_out(job))


@router.get("/quota")
async def get_quota(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    today = datetime.now(UTC).strftime("%Y-%m-%d")
    rows = (
        await db.scalars(
            select(AIUsageQuota).where(
                AIUsageQuota.project_id == ctx.project.id,
                AIUsageQuota.user_id == ctx.user.id,
                AIUsageQuota.usage_date == today,
            )
        )
    ).all()
    used_map = {r.operation_key: r.usage_count for r in rows}
    return ok(
        {
            "date_utc": today,
            "operations": {
                key: {
                    "used": used_map.get(key, 0),
                    "daily_limit": pol.daily_limit_per_user,
                    "remaining": max(0, pol.daily_limit_per_user - used_map.get(key, 0)),
                }
                for key, pol in OPERATION_REGISTRY.items()
            },
        }
    )
