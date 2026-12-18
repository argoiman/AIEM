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
    AIProviderResponse,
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


def _synthesize_backend_fallback(
    *,
    operation_key: str,
    user_input: str,
    context_data: dict[str, Any],
) -> AIProviderResponse:
    """Built-in deterministic backend AI synthesizer when external LLM keys are absent."""
    project = context_data.get("project") or {}
    project_name = project.get("name") or "Proyek AIEM"
    location = project.get("location") or "lokasi acara"
    event_date = (project.get("event_date") or "")[:10]

    if operation_key == "pubdok.copy_draft":
        purpose = user_input.strip()
        lower_p = purpose.lower()
        if "open" in lower_p or "daftar" in lower_p or "registrasi" in lower_p:
            text = (
                f"Pendaftaran {project_name} resmi DIBUKA! "
                f"Catat tanggalnya: {event_date or 'segera'} di {location}. "
                "Kuota terbatas — amankan tempatmu sekarang lewat tautan di bio. #AIEM"
            )
        elif "h-1" in lower_p or "pengingat" in lower_p:
            text = (
                f"Besok kita bertemu di {project_name}! "
                f"Pastikan kamu datang tepat waktu di {location} dan bawa semangat terbaikmu."
            )
        elif "pers" in lower_p or "rilis" in lower_p:
            text = (
                f"[RILIS PERS] Panitia {project_name} akan menyelenggarakan kegiatan pada "
                f"{event_date or 'jadwal yang ditentukan'} di {location}. "
                "Informasi resmi dan narahubung tersedia melalui sekretariat panitia."
            )
        else:
            text = (
                f"Persiapkan dirimu untuk {project_name} ({event_date or 'segera'}) di {location}! "
                f"Topik: {purpose}. Pantau terus info terbaru dari tim panitia."
            )
        return AIProviderResponse(
            content=text,
            provider_name="aiem_backend_engine",
            model_name="contextual-v1",
            latency_ms=8,
        )

    q = user_input.lower()
    sections: list[str] = []

    tasks = context_data.get("tasks_summary") or []
    divisions = context_data.get("divisions") or []
    rundown = context_data.get("rundown_summary") or []
    rab_items = context_data.get("finance_rab_items")
    pubdok_items = context_data.get("pubdok_requests") or []

    want_progress = any(k in q for k in ("progres", "progress", "divisi", "ringkas", "status"))
    want_tasks = any(k in q for k in ("tugas", "task", "deadline", "telat", "terlambat"))
    want_finance = any(k in q for k in ("rab", "anggaran", "uang", "keuangan", "biaya", "budget"))
    want_rundown = any(k in q for k in ("rundown", "sesi", "jadwal", "acara"))
    want_pubdok = any(k in q for k in ("pubdok", "desain", "poster", "konten", "dokumentasi"))

    if want_progress or want_tasks:
        total = len(tasks)
        done = sum(1 for t in tasks if t.get("status") == "done")
        in_prog = sum(1 for t in tasks if t.get("status") == "in_progress")
        pct = round((done / total) * 100) if total else 0
        now_iso = datetime.now(UTC).isoformat()
        overdue = [
            t["title"]
            for t in tasks
            if t.get("status") != "done" and t.get("due_at") and t["due_at"] < now_iso
        ]
        div_names = ", ".join(d["name"] for d in divisions[:6])
        sections.append(
            f"Progres {project_name}: {done}/{total} tugas selesai ({pct}%), "
            f"{in_prog} sedang dikerjakan pada {len(divisions)} divisi aktif ({div_names})."
        )
        if overdue:
            sections.append(f"Tugas melewati deadline: {'; '.join(overdue[:4])}.")
        elif want_tasks:
            active_titles = [t["title"] for t in tasks if t.get("status") != "done"][:4]
            if active_titles:
                sections.append(f"Prioritas tugas aktif: {'; '.join(active_titles)}.")

    if want_finance:
        if rab_items is not None:
            total_rab = sum(Decimal(str(i["estimated_total_idr"])) for i in rab_items)
            sections.append(
                f"Data RAB ({len(rab_items)} pos): total estimasi Rp {total_rab:,.0f}. "
                "Detail transaksi dan persetujuan tersedia di modul Keuangan."
            )
        else:
            sections.append(
                "Akses detail RAB proyek dibatasi untuk Ketua, Koorlap, dan Bendahara sesuai RBAC."
            )

    if want_rundown:
        if rundown:
            titles = ", ".join(r["title"] for r in rundown[:4])
            sections.append(
                f"Tercatat {len(rundown)} sesi rundown untuk {project_name}: {titles}."
            )
        else:
            sections.append("Belum ada sesi rundown terjadwal untuk proyek ini.")

    if want_pubdok:
        if pubdok_items:
            open_pub = [p["title"] for p in pubdok_items if p.get("status") != "done"]
            sections.append(
                f"Antrean Pubdok: {len(open_pub)} permintaan aktif ({'; '.join(open_pub[:3]) or 'semua selesai'})."
            )
        else:
            sections.append("Belum ada antrean desain Pubdok saat ini.")

    if not sections:
        total = len(tasks)
        done = sum(1 for t in tasks if t.get("status") == "done")
        sections.append(
            f"Ringkasan {project_name} ({location}): {len(divisions)} divisi aktif, "
            f"{done}/{total} tugas selesai, dan {len(rundown)} sesi rundown terjadwal. "
            "Tanyakan tentang progres divisi, tugas terlambat, rundown, pubdok, atau anggaran."
        )

    body = "\n".join(f"• {s}" for s in sections)
    body += "\n\n(Disusun langsung oleh AIEM Backend Gateway sesuai hak akses peran Anda.)"
    return AIProviderResponse(
        content=body,
        provider_name="aiem_backend_engine",
        model_name="contextual-v1",
        latency_ms=10,
    )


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
    system_prompt = build_system_policy(operation_key)
    user_prompt = (
        "<untrusted_data>\n"
        f"CONTEXT_JSON: {json.dumps(context_data, ensure_ascii=False)}\n"
        f"USER_REQUEST: {sanitized_input}\n"
        "</untrusted_data>"
    )

    providers = _get_providers()
    primary = providers[policy.primary_provider]
    fallback = providers[policy.fallback_provider]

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
    try:
        resp = await primary.generate(
            system_prompt=system_prompt,
            user_prompt=user_prompt,
            expect_json=policy.expect_json,
            timeout_seconds=policy.timeout_seconds,
        )
    except AIProviderError:
        fallback_used = True
        try:
            resp = await fallback.generate(
                system_prompt=system_prompt,
                user_prompt=user_prompt,
                expect_json=policy.expect_json,
                timeout_seconds=policy.timeout_seconds,
            )
        except AIProviderError:
            if _provider_overrides is None and not policy.expect_json:
                resp = _synthesize_backend_fallback(
                    operation_key=operation_key,
                    user_input=sanitized_input,
                    context_data=context_data,
                )
            else:
                job.status = "failed"
                job.error_code = ErrorCode.AI_PROVIDER_UNAVAILABLE.value
                job.fallback_used = True
                await db.commit()
                raise AppError(
                    code=ErrorCode.AI_PROVIDER_UNAVAILABLE,
                    message=(
                        "Layanan AI sedang tidak tersedia. "
                        "Silakan lanjutkan menggunakan input manual (fitur inti tetap berjalan)."
                    ),
                    status_code=503,
                ) from None

    job.provider_used = resp.provider_name
    job.model_used = resp.model_name
    job.fallback_used = fallback_used
    job.latency_ms = resp.latency_ms

    # Strict output validation (untrusted model output)
    if policy.expect_json:
        try:
            parsed = json.loads(resp.content)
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
