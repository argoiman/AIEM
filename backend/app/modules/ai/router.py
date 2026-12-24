import html
import re
import uuid
from datetime import UTC, datetime, timedelta, timezone

from fastapi import APIRouter, Depends
from pydantic import BaseModel, Field
from sqlalchemy import delete, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext, get_project_context, require_permission
from app.core.errors import AppError, ErrorCode
from app.core.permissions import Permission, ProjectRole
from app.core.schemas import ok
from app.db.session import get_db
from app.integrations.storage.local_private import LocalPrivateStorage
from app.modules.ai import service
from app.modules.ai.models import AIJob, AIUsageQuota
from app.modules.ai.registry import OPERATION_REGISTRY
from app.modules.audit.service import record_audit
from app.modules.divisions.models import Division
from app.modules.documents.models import DocumentRequest, ProjectDocument
from app.modules.rundown.models import RundownSession
from app.modules.tasks.models import Task

WIB = timezone(timedelta(hours=7))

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


class AITaskPlanRequest(BaseModel):
    event_overview: str = Field(min_length=5, max_length=1500)
    event_scope: str = Field(default="Fakultas", max_length=120)
    target_participants: int = Field(default=200, ge=10, le=100000)
    preparation_duration: str = Field(default="1 Bulan", max_length=120)
    key_requirements: str = Field(default="", max_length=1200)
    focus_division_ids: list[str] = Field(default_factory=list)


class AIApplyTaskItem(BaseModel):
    division_id: uuid.UUID
    title: str = Field(min_length=2, max_length=240)
    description: str | None = Field(default=None, max_length=2000)
    priority: str = Field(default="medium", pattern="^(low|medium|high)$")
    due_at: datetime | None = None


class AIApplyTasksRequest(BaseModel):
    job_id: uuid.UUID | None = None
    tasks: list[AIApplyTaskItem] = Field(min_length=1, max_length=60)


class AIRundownPlanRequest(BaseModel):
    event_overview: str = Field(min_length=5, max_length=1500)
    event_type: str = Field(default="Seminar / Talkshow", max_length=120)
    start_time_wib: str = Field(default="08:00", pattern=r"^\d{2}:\d{2}$")
    end_time_wib: str = Field(default="15:00", pattern=r"^\d{2}:\d{2}$")
    target_participants: int = Field(default=300, ge=10, le=100000)
    required_segments: list[str] = Field(default_factory=list)
    technical_notes: str = Field(default="", max_length=1200)


class AIApplyRundownSession(BaseModel):
    title: str = Field(min_length=2, max_length=200)
    category: str = Field(
        default="other", pattern="^(registration|ceremony|speaker|break|other)$"
    )
    start_time_wib: str = Field(pattern=r"^\d{2}:\d{2}$")
    duration_minutes: int = Field(ge=5, le=720)
    public_notes: str | None = Field(default=None, max_length=1500)
    core_committee_notes: str | None = Field(default=None, max_length=2000)
    leader_attendance_required: bool = False


class AIApplyRundownRequest(BaseModel):
    job_id: uuid.UUID | None = None
    replace_existing: bool = False
    sessions: list[AIApplyRundownSession] = Field(min_length=1, max_length=40)


class AILetterGenerateRequest(BaseModel):
    letter_type: str = Field(default="undangan", max_length=64)
    recipient_name: str = Field(min_length=2, max_length=200)
    recipient_institution: str = Field(default="", max_length=200)
    subject_hint: str = Field(min_length=3, max_length=240)
    purpose_details: str = Field(min_length=5, max_length=2000)
    event_time_wib: str = Field(default="08.00 – 12.45 WIB", max_length=120)
    event_location: str = Field(default="", max_length=240)
    organization_name: str = Field(default="Panitia Pelaksana", max_length=200)
    signer_leader: str = Field(default="Ketua Pelaksana", max_length=160)
    signer_secretary: str = Field(default="Sekretaris Panitia", max_length=160)
    tone: str = Field(default="Resmi Akademik / Organisasi", max_length=100)


class AIApplyLetterRequest(BaseModel):
    job_id: uuid.UUID | None = None
    letter_type: str = Field(default="undangan", max_length=64)
    title: str = Field(min_length=2, max_length=200)
    letter_number: str = Field(default="", max_length=120)
    recipient_name: str = Field(default="", max_length=200)
    subject: str = Field(default="", max_length=240)
    full_text: str = Field(min_length=10, max_length=20000)
    save_to_vault: bool = True
    visibility: str = Field(default="all_committee", max_length=32)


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


@router.get("/assistant/history")
async def assistant_history(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    """Ambil riwayat percakapan SatarVen AI pengguna pada proyek aktif."""
    rows = (
        await db.scalars(
            select(AIJob)
            .where(
                AIJob.project_id == ctx.project.id,
                AIJob.requester_user_id == ctx.user.id,
                AIJob.operation_key == "assistant.project_qa",
                AIJob.status != "failed",
            )
            .order_by(AIJob.created_at.desc())
            .limit(40)
        )
    ).all()
    items = []
    for job in reversed(rows):
        meta = job.context_meta_json or {}
        out = job.output_json or {}
        answer_text = out.get("text", "") if isinstance(out, dict) else str(out)
        if not answer_text:
            continue
        items.append(
            {
                "job_id": str(job.id),
                "prompt": str(meta.get("user_prompt") or "").strip(),
                "answer": str(answer_text).strip(),
                "provider_used": job.provider_used,
                "fallback_used": job.fallback_used,
                "context_scopes": meta.get("included_scopes", []),
                "created_at": job.created_at.isoformat() if job.created_at else None,
            }
        )
    return ok(items)


@router.delete("/assistant/history")
async def clear_assistant_history(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    await db.execute(
        delete(AIJob).where(
            AIJob.project_id == ctx.project.id,
            AIJob.requester_user_id == ctx.user.id,
            AIJob.operation_key == "assistant.project_qa",
        )
    )
    await db.commit()
    return ok({"cleared": True})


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


@router.post("/tasks/generate")
async def generate_division_tasks(
    body: AITaskPlanRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.PROJECT_MANAGE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    focus_note = (
        f"Fokus divisi (division_id): {', '.join(body.focus_division_ids)}."
        if body.focus_division_ids
        else "Buat rekomendasi lengkap untuk SEMUA divisi aktif pada proyek."
    )
    prompt = (
        f"Acara tentang: {body.event_overview.strip()}\n"
        f"Skala / Scope acara: {body.event_scope.strip()}\n"
        f"Target peserta: {body.target_participants} orang\n"
        f"Durasi persiapan / timeline: {body.preparation_duration.strip()}\n"
        f"Kebutuhan utama & catatan khusus: {body.key_requirements.strip() or 'Standar operasional lengkap'}\n"
        f"{focus_note}\n"
        "Berikan 4 sampai 5 tugas konkret, terukur, dan terurut sesuai timeline (H-sekian) "
        "untuk setiap divisi dengan judul jelas dan keterangan langkah kerja yang mudah dipahami panitia."
    )
    job = await service.execute_ai_operation(
        db,
        ctx=ctx,
        operation_key="tasks.generate_plan",
        user_input=prompt,
    )
    return ok(_job_out(job))


@router.post("/tasks/apply")
async def apply_generated_tasks(
    body: AIApplyTasksRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.PROJECT_MANAGE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    valid_div_ids = set(
        (
            await db.scalars(
                select(Division.id).where(
                    Division.project_id == ctx.project.id,
                    Division.status == "active",
                )
            )
        ).all()
    )
    created: list[Task] = []
    for item in body.tasks:
        if item.division_id not in valid_div_ids:
            continue
        t = Task(
            project_id=ctx.project.id,
            division_id=item.division_id,
            title=item.title.strip(),
            description=(item.description or "").strip() or None,
            priority=item.priority,
            status="todo",
            due_at=item.due_at,
            source_type="ai_recommended",
            created_by=ctx.user.id,
        )
        db.add(t)
        created.append(t)

    if body.job_id is not None:
        job = await db.scalar(
            select(AIJob).where(
                AIJob.id == body.job_id,
                AIJob.project_id == ctx.project.id,
            )
        )
        if job is not None and job.status == "needs_review":
            job.status = "approved"
            job.reviewer_user_id = ctx.user.id
            job.reviewed_at = datetime.now(UTC)

    await db.flush()
    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="ai.tasks.apply",
        resource_type="project",
        resource_id=ctx.project.id,
        summary={"created_count": len(created)},
    )
    await db.commit()
    return ok(
        {
            "created_count": len(created),
            "tasks": [
                {
                    "id": str(t.id),
                    "division_id": str(t.division_id),
                    "title": t.title,
                    "description": t.description,
                    "priority": t.priority,
                    "status": t.status,
                    "due_at": t.due_at.isoformat() if t.due_at else None,
                    "source_type": t.source_type,
                    "updated_at": t.updated_at.isoformat() if t.updated_at else None,
                }
                for t in created
            ],
        }
    )


@router.post("/rundown/generate")
async def generate_rundown_plan(
    body: AIRundownPlanRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.RUNDOWN_OPERATE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    segments_text = (
        ", ".join(body.required_segments)
        if body.required_segments
        else "Registrasi, Pembukaan, Sesi Utama, Ishoma/Break, Penutupan"
    )
    prompt = (
        f"Konsep & tujuan acara: {body.event_overview.strip()}\n"
        f"Jenis acara: {body.event_type.strip()}\n"
        f"Rentang waktu acara (WIB): {body.start_time_wib} – {body.end_time_wib} WIB\n"
        f"Estimasi peserta: {body.target_participants} orang\n"
        f"Segmen wajib: {segments_text}\n"
        f"Catatan teknis & kebutuhan khusus: {body.technical_notes.strip() or 'Standar panggung, sound, proyektor, dan mobilisasi peserta'}\n"
        "Susun rundown detail berurutan dari jam mulai sampai jam selesai (WIB) tanpa jeda kosong/bentrok, "
        "lengkapi catatan peserta (public_notes) dan instruksi teknis kru/MC/operator (core_committee_notes) di setiap sesi."
    )
    job = await service.execute_ai_operation(
        db,
        ctx=ctx,
        operation_key="rundown.generate_plan",
        user_input=prompt,
    )
    return ok(_job_out(job))


@router.post("/rundown/apply")
async def apply_generated_rundown(
    body: AIApplyRundownRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.RUNDOWN_OPERATE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    if body.replace_existing:
        await db.execute(
            delete(RundownSession).where(RundownSession.project_id == ctx.project.id)
        )
        await db.flush()

    ev_dt = ctx.project.event_date or datetime.now(UTC)
    if ev_dt.tzinfo is None:
        ev_dt = ev_dt.replace(tzinfo=UTC)
    ev_wib = ev_dt.astimezone(WIB)

    existing_count = 0
    if not body.replace_existing:
        existing_rows = (
            await db.scalars(
                select(RundownSession.sort_order).where(
                    RundownSession.project_id == ctx.project.id
                )
            )
        ).all()
        existing_count = (max(existing_rows) + 1) if existing_rows else 0

    created: list[RundownSession] = []
    for idx, item in enumerate(body.sessions):
        hh, mm = map(int, item.start_time_wib.split(":"))
        start_wib = datetime(
            ev_wib.year,
            ev_wib.month,
            ev_wib.day,
            min(max(hh, 0), 23),
            min(max(mm, 0), 59),
            tzinfo=WIB,
        )
        dur_sec = item.duration_minutes * 60
        start_utc = start_wib.astimezone(UTC)
        end_utc = start_utc + timedelta(seconds=dur_sec)
        sess = RundownSession(
            project_id=ctx.project.id,
            title=item.title.strip(),
            category=item.category,
            sort_order=existing_count + idx,
            planned_start_at=start_utc,
            planned_end_at=end_utc,
            planned_duration_sec=dur_sec,
            public_notes=(item.public_notes or "").strip() or None,
            core_committee_notes=(item.core_committee_notes or "").strip() or None,
            leader_attendance_required=item.leader_attendance_required,
            status="scheduled",
        )
        db.add(sess)
        created.append(sess)

    if body.job_id is not None:
        job = await db.scalar(
            select(AIJob).where(
                AIJob.id == body.job_id,
                AIJob.project_id == ctx.project.id,
            )
        )
        if job is not None and job.status == "needs_review":
            job.status = "approved"
            job.reviewer_user_id = ctx.user.id
            job.reviewed_at = datetime.now(UTC)

    await db.flush()
    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="ai.rundown.apply",
        resource_type="project",
        resource_id=ctx.project.id,
        summary={
            "created_count": len(created),
            "replace_existing": body.replace_existing,
        },
    )
    await db.commit()
    return ok(
        {
            "created_count": len(created),
            "replace_existing": body.replace_existing,
            "sessions": [
                {
                    "id": str(s.id),
                    "title": s.title,
                    "category": s.category,
                    "planned_start_at": s.planned_start_at.isoformat(),
                    "planned_end_at": s.planned_end_at.isoformat(),
                    "planned_duration_sec": s.planned_duration_sec,
                    "public_notes": s.public_notes,
                    "core_committee_notes": s.core_committee_notes,
                    "leader_attendance_required": s.leader_attendance_required,
                    "status": s.status,
                }
                for s in created
            ],
        }
    )


@router.post("/letters/generate")
async def generate_letter_draft(
    body: AILetterGenerateRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    loc = body.event_location.strip() or (ctx.project.location_text or "Lokasi acara")
    prompt = (
        f"Jenis surat: {body.letter_type.strip()}\n"
        f"Instansi/Panitia pengirim: {body.organization_name.strip()}\n"
        f"Kepada (Penerima): {body.recipient_name.strip()}\n"
        f"Instansi/Jabatan penerima: {body.recipient_institution.strip() or '-'}\n"
        f"Perihal / Topik surat: {body.subject_hint.strip()}\n"
        f"Detail maksud & keperluan surat: {body.purpose_details.strip()}\n"
        f"Waktu kegiatan (WIB): {body.event_time_wib.strip()}\n"
        f"Lokasi kegiatan: {loc}\n"
        f"Penandatangan 1: {body.signer_leader.strip()}\n"
        f"Penandatangan 2: {body.signer_secretary.strip()}\n"
        f"Gaya bahasa: {body.tone.strip()}\n"
        "Buat draf surat resmi kepanitiaan Indonesia yang sangat rapi, lengkap, sopan, sesuai PUEBI, "
        "dan langsung siap dipakai tanpa placeholder kosong."
    )
    job = await service.execute_ai_operation(
        db,
        ctx=ctx,
        operation_key="letters.generate_draft",
        user_input=prompt,
    )
    return ok(_job_out(job))


@router.post("/letters/apply")
async def apply_generated_letter(
    body: AIApplyLetterRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    is_leader = ctx.role == ProjectRole.PROJECT_LEADER
    req_status = "approved" if (is_leader and body.save_to_vault) else "drafting"
    stamp_code = (
        f"AIEM-LTR-{datetime.now(WIB).strftime('%Y%m%d')}-{str(uuid.uuid4())[:6].upper()}"
        if req_status == "approved"
        else None
    )

    safe_slug = re.sub(r"[^a-zA-Z0-9_-]+", "_", body.title.strip()).strip("_")[:48] or "surat_resmi"
    doc_html = (
        "<!DOCTYPE html><html lang='id'><head><meta charset='utf-8'>"
        f"<title>{html.escape(body.title.strip())}</title>"
        "<style>"
        "body{font-family:'Times New Roman',Georgia,serif;font-size:12pt;line-height:1.55;"
        "max-width:720px;margin:32px auto;color:#111;padding:0 24px;}"
        ".kop{border-bottom:3px double #102E66;padding-bottom:10px;margin-bottom:18px;text-align:center;}"
        ".kop h2{margin:0;color:#102E66;font-size:15pt;letter-spacing:0.5px;}"
        ".kop p{margin:4px 0 0;font-size:10pt;color:#444;}"
        "pre{white-space:pre-wrap;font-family:'Times New Roman',Georgia,serif;font-size:12pt;margin:0;}"
        ".stamp{margin-top:24px;font-size:9.5pt;color:#2257B6;border-top:1px solid #ddd;padding-top:8px;}"
        "</style></head><body>"
        f"<div class='kop'><h2>{html.escape(ctx.project.name.upper())}</h2>"
        f"<p>Dokumen Resmi Kepanitiaan · AIEM Sekretariat Digital</p></div>"
        f"<pre>{html.escape(body.full_text.strip())}</pre>"
        + (
            f"<div class='stamp'>Disahkan secara digital melalui AIEM · Kode: {stamp_code}</div>"
            if stamp_code
            else ""
        )
        + "</body></html>"
    )

    storage = LocalPrivateStorage()
    object_key, _mime = storage.save(
        project_id=ctx.project.id,
        filename=f"{safe_slug}.doc",
        content=doc_html.encode("utf-8"),
    )

    notes_summary = (
        f"Kepada: {body.recipient_name.strip() or '-'} | "
        f"Nomor: {body.letter_number.strip() or '-'} | "
        f"Hal: {body.subject.strip() or body.title.strip()}\n\n"
        f"{body.full_text.strip()[:1200]}"
    )

    doc_req = DocumentRequest(
        project_id=ctx.project.id,
        requester_user_id=ctx.user.id,
        requester_division_id=ctx.division_id,
        letter_type=body.letter_type.strip()[:64],
        title=body.title.strip(),
        notes=notes_summary,
        status=req_status,
        draft_file_ref=object_key,
        approved_by=ctx.user.id if req_status == "approved" else None,
        approved_at=datetime.now(UTC) if req_status == "approved" else None,
        internal_stamp_code=stamp_code,
    )
    db.add(doc_req)

    vault_doc: ProjectDocument | None = None
    if body.save_to_vault:
        vis_map = {
            "coordinators": "coordinator_up",
            "division_internal": "division_only",
        }
        normalized_vis = vis_map.get(body.visibility.strip(), body.visibility.strip())
        vault_doc = ProjectDocument(
            project_id=ctx.project.id,
            division_id=ctx.division_id,
            category="letter",
            title=body.title.strip(),
            visibility=normalized_vis,
            file_key=object_key,
            uploaded_by=ctx.user.id,
            internal_stamp_code=stamp_code,
        )
        db.add(vault_doc)

    if body.job_id is not None:
        job = await db.scalar(
            select(AIJob).where(
                AIJob.id == body.job_id,
                AIJob.project_id == ctx.project.id,
            )
        )
        if job is not None and job.status == "needs_review":
            job.status = "approved"
            job.reviewer_user_id = ctx.user.id
            job.reviewed_at = datetime.now(UTC)

    await db.flush()
    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="ai.letters.apply",
        resource_type="document_request",
        resource_id=doc_req.id,
        summary={
            "title": doc_req.title,
            "letter_type": doc_req.letter_type,
            "save_to_vault": body.save_to_vault,
        },
    )
    await db.commit()
    return ok(
        {
            "request_id": str(doc_req.id),
            "status": doc_req.status,
            "file_key": object_key,
            "document_id": str(vault_doc.id) if vault_doc else None,
            "internal_stamp_code": stamp_code,
        }
    )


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
