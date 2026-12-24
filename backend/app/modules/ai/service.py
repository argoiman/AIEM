import json
import uuid
from datetime import UTC, datetime
from decimal import Decimal
from typing import Any

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext
from app.core.errors import AppError, ErrorCode
from app.core.permissions import ProjectRole
from app.integrations.ai_providers.adapters import build_default_providers
from app.integrations.ai_providers.base import (
    AIProviderAdapter,
    AIProviderError,
)
from app.modules.ai.context import (
    build_authorized_context,
    build_system_policy,
    is_out_of_domain_or_injection,
    scrub_pii,
)
from app.modules.ai.models import AIJob, AIUsageQuota
from app.modules.ai.registry import OPERATION_REGISTRY
from app.modules.audit.service import record_audit
from app.modules.blueprint.schemas import BlueprintElementInput
from app.modules.blueprint.service import validate_blueprint_geometry

# Test hook: override provider adapters cleanly in unit/integration tests
_provider_overrides: dict[str, AIProviderAdapter] | None = None


def set_provider_overrides(overrides: dict[str, AIProviderAdapter] | None) -> None:
    global _provider_overrides
    _provider_overrides = overrides


def _get_providers() -> dict[str, AIProviderAdapter]:
    if _provider_overrides is not None:
        return _provider_overrides
    return build_default_providers()


async def _check_and_increment_quota(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    operation_key: str,
    daily_limit: int,
) -> int:
    today = datetime.now(UTC).strftime("%Y-%m-%d")
    quota = await db.scalar(
        select(AIUsageQuota).where(
            AIUsageQuota.project_id == ctx.project.id,
            AIUsageQuota.user_id == ctx.user.id,
            AIUsageQuota.operation_key == operation_key,
            AIUsageQuota.usage_date == today,
        )
    )
    if quota is not None and quota.usage_count >= daily_limit:
        raise AppError(
            code=ErrorCode.RATE_LIMITED,
            message=f"Kuota harian AI untuk operasi {operation_key} telah tercapai.",
            status_code=429,
        )
    if quota is None:
        quota = AIUsageQuota(
            project_id=ctx.project.id,
            user_id=ctx.user.id,
            operation_key=operation_key,
            usage_date=today,
            usage_count=1,
        )
        db.add(quota)
    else:
        quota.usage_count += 1
    await db.flush()
    return quota.usage_count


async def execute_ai_operation(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    operation_key: str,
    user_input: str,
    extra_params: dict[str, Any] | None = None,
    source_resource_type: str | None = None,
    source_resource_id: uuid.UUID | None = None,
) -> AIJob:
    """Central AI Gateway orchestrator with RBAC, quota, failover, validation & HITL."""
    policy = OPERATION_REGISTRY.get(operation_key)
    if policy is None:
        raise AppError(
            code=ErrorCode.VALIDATION_ERROR,
            message="Operasi AI tidak terdaftar pada AI Gateway.",
            status_code=400,
        )
    if policy.required_permission not in ctx.permissions:
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak memiliki izin menggunakan operasi AI ini.",
            status_code=403,
        )
    if (
        policy.required_module is not None
        and ctx.role != ProjectRole.PROJECT_LEADER
        and policy.required_module not in ctx.enabled_modules
    ):
        raise AppError(
            code=ErrorCode.MODULE_DISABLED,
            message=f"Operasi AI ini memerlukan modul {policy.required_module.value}.",
            status_code=403,
        )
    if is_out_of_domain_or_injection(user_input):
        raise AppError(
            code=ErrorCode.AI_CONTEXT_OUT_OF_SCOPE,
            message=(
                "Pertanyaan berada di luar ruang lingkup operasional AIEM. "
                "Gunakan Asisten AI hanya untuk pekerjaan kepanitiaan proyek aktif."
            ),
            status_code=400,
        )

    await _check_and_increment_quota(
        db, ctx=ctx, operation_key=operation_key, daily_limit=policy.daily_limit_per_user
    )

    context_data, audit_meta = await build_authorized_context(db, ctx=ctx)
    sanitized_input = scrub_pii(user_input)
    audit_meta = {**audit_meta, "user_prompt": sanitized_input[:2000]}
    system_prompt = build_system_policy(operation_key)
    user_prompt = (
        "<untrusted_data>\n"
        f"CONTEXT_JSON: {json.dumps(context_data, ensure_ascii=False)}\n"
        f"USER_REQUEST: {sanitized_input}\n"
        "</untrusted_data>"
    )

    providers = _get_providers()

    job = AIJob(
        project_id=ctx.project.id,
        operation_key=operation_key,
        requester_user_id=ctx.user.id,
        source_resource_type=source_resource_type,
        source_resource_id=source_resource_id,
        status="processing",
        context_meta_json=audit_meta,
    )
    db.add(job)
    await db.flush()

    resp = None
    fallback_used = False
    candidate_names = [policy.primary_provider, policy.fallback_provider]
    if _provider_overrides is None:
        for extra_name in ("groq", "gemini", "openrouter", "jev_ai"):
            if extra_name not in candidate_names and extra_name in providers:
                candidate_names.append(extra_name)

    last_error: AIProviderError | None = None
    for idx, pname in enumerate(candidate_names):
        adapter = providers[pname]
        if idx > 0:
            fallback_used = True
        try:
            resp = await adapter.generate(
                system_prompt=system_prompt,
                user_prompt=user_prompt,
                expect_json=policy.expect_json,
                timeout_seconds=policy.timeout_seconds,
            )
            break
        except AIProviderError as exc:
            last_error = exc
            continue

    if resp is None:
        job.status = "failed"
        job.error_code = ErrorCode.AI_PROVIDER_UNAVAILABLE.value
        job.fallback_used = True
        await db.commit()
        raise AppError(
            code=ErrorCode.AI_PROVIDER_UNAVAILABLE,
            message=(
                "Layanan AI sedang tidak tersedia atau API key penyedia AI belum terpasang di server. "
                "Pastikan GROQ_API_KEY / GEMINI_API_KEY / OPENROUTER_API_KEY sudah dikonfigurasi di backend."
            ),
            status_code=503,
        ) from last_error

    job.provider_used = resp.provider_name
    job.model_used = resp.model_name
    job.fallback_used = fallback_used
    job.latency_ms = resp.latency_ms

    # Strict output validation (untrusted model output)
    if policy.expect_json:
        try:
            raw_text = resp.content.strip()
            if raw_text.startswith("```"):
                raw_text = raw_text.split("\n", 1)[-1]
                if raw_text.endswith("```"):
                    raw_text = raw_text[:-3].strip()
            parsed = json.loads(raw_text)
            if not isinstance(parsed, dict):
                raise ValueError("Output JSON harus berupa object.")
        except (json.JSONDecodeError, ValueError) as exc:
            job.status = "failed"
            job.error_code = ErrorCode.AI_OUTPUT_INVALID.value
            await db.commit()
            raise AppError(
                code=ErrorCode.AI_OUTPUT_INVALID,
                message="Output terstruktur AI tidak valid. Gunakan jalur manual atau coba lagi.",
                status_code=502,
            ) from exc

        # Deterministic domain validation for blueprint.generate
        if operation_key == "blueprint.generate":
            room = parsed.get("room") or {}
            rw = Decimal(str(room.get("width", (extra_params or {}).get("room_width", 0))))
            rh = Decimal(str(room.get("height", (extra_params or {}).get("room_height", 0))))
            raw_elems = parsed.get("elements") or []
            try:
                elem_inputs = [
                    BlueprintElementInput(
                        source_element_id=str(e["element_id"]),
                        element_type=str(e["type"]),
                        label=str(e["label"]),
                        x=Decimal(str(e["x"])),
                        y=Decimal(str(e["y"])),
                        width=Decimal(str(e["width"])),
                        height=Decimal(str(e["height"])),
                        quantity=int(e.get("quantity", 1)),
                    )
                    for e in raw_elems
                ]
            except (KeyError, ValueError, TypeError) as exc:
                job.status = "failed"
                job.error_code = ErrorCode.AI_OUTPUT_INVALID.value
                await db.commit()
                raise AppError(
                    code=ErrorCode.AI_OUTPUT_INVALID,
                    message="Skema elemen blueprint dari AI tidak valid.",
                    status_code=422,
                ) from exc

            geo_errors = validate_blueprint_geometry(
                room_width=rw, room_height=rh, elements=elem_inputs
            )
            if geo_errors:
                job.status = "failed"
                job.error_code = ErrorCode.AI_OUTPUT_INVALID.value
                await db.commit()
                raise AppError(
                    code=ErrorCode.AI_OUTPUT_INVALID,
                    message="Koordinat blueprint dari AI gagal validasi geometri backend.",
                    status_code=422,
                    details=[{"msg": e} for e in geo_errors],
                )
        job.output_json = parsed
    else:
        job.output_json = {"text": resp.content}

    job.status = "needs_review" if policy.requires_human_review else "applied"
    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action=f"ai.{operation_key}",
        resource_type="ai_job",
        resource_id=job.id,
        summary={
            "provider": job.provider_used,
            "fallback_used": job.fallback_used,
            "status": job.status,
            "scopes": audit_meta["included_scopes"],
        },
    )
    await db.commit()
    await db.refresh(job)
    return job


async def review_ai_job(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    job_id: uuid.UUID,
    decision: str,
    reviewer_notes: str | None = None,
) -> AIJob:
    job = await db.scalar(
        select(AIJob).where(AIJob.id == job_id, AIJob.project_id == ctx.project.id)
    )
    if job is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="AI job tidak ditemukan.",
            status_code=404,
        )
    if job.status != "needs_review":
        raise AppError(
            code=ErrorCode.INVALID_STATE_TRANSITION,
            message="AI job tidak dalam status menunggu peninjauan.",
            status_code=409,
        )
    job.status = "approved" if decision == "approve" else "rejected"
    job.reviewer_user_id = ctx.user.id
    job.reviewed_at = datetime.now(UTC)
    job.reviewer_notes = reviewer_notes
    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action=f"ai.job.{job.status}",
        resource_type="ai_job",
        resource_id=job.id,
    )
    await db.commit()
    await db.refresh(job)
    return job
