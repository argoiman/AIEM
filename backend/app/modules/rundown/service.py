import uuid
from datetime import UTC, datetime, timedelta

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext
from app.core.errors import AppError, ErrorCode
from app.core.permissions import ModuleKey, ProjectRole
from app.modules.audit.service import record_audit
from app.modules.rundown.models import (
    RundownSession,
    ScheduleChangeLog,
    SessionReadiness,
    SessionResponsibility,
)
from app.modules.rundown.schemas import (
    AddResponsibilityRequest,
    CreateRundownSessionRequest,
    RundownSessionOut,
    ShiftScheduleRequest,
    UpdateRundownSessionRequest,
    UpsertReadinessRequest,
)


def _as_utc(dt: datetime) -> datetime:
    return dt if dt.tzinfo is not None else dt.replace(tzinfo=UTC)


def _can_edit_rundown_plan(ctx: ProjectContext) -> bool:
    if ctx.role in {ProjectRole.PROJECT_LEADER, ProjectRole.FIELD_COORDINATOR}:
        return True
    return ModuleKey.RUNDOWN_COORDINATION in ctx.enabled_modules


async def _hydrate_session(
    db: AsyncSession,
    session: RundownSession,
    *,
    include_core_notes: bool = True,
) -> RundownSessionOut:
    readiness = (
        await db.scalars(
            select(SessionReadiness).where(SessionReadiness.session_id == session.id)
        )
    ).all()
    responsibilities = (
        await db.scalars(
            select(SessionResponsibility).where(SessionResponsibility.session_id == session.id)
        )
    ).all()
    return RundownSessionOut(
        id=session.id,
        project_id=session.project_id,
        title=session.title,
        category=session.category,
        sort_order=session.sort_order,
        planned_start_at=session.planned_start_at,
        planned_end_at=session.planned_end_at,
        planned_duration_sec=session.planned_duration_sec,
        public_notes=session.public_notes,
        core_committee_notes=session.core_committee_notes if include_core_notes else None,
        leader_attendance_required=session.leader_attendance_required,
        actual_start_at=session.actual_start_at,
        actual_end_at=session.actual_end_at,
        delta_sec=session.delta_sec,
        status=session.status,
        version=session.version,
        readiness=[
            {
                "division_id": str(r.division_id),
                "is_ready": r.is_ready,
                "notes": r.notes,
                "updated_at": r.updated_at.isoformat(),
            }
            for r in readiness
        ],
        responsibilities=[
            {
                "id": str(resp.id),
                "division_id": str(resp.division_id),
                "pic_user_id": str(resp.pic_user_id) if resp.pic_user_id else None,
                "requirement_label": resp.requirement_label,
            }
            for resp in responsibilities
        ],
    )


async def list_rundown(
    db: AsyncSession,
    *,
    project_id: uuid.UUID,
    layer: str = "core",
) -> list[RundownSessionOut]:
    include_core = layer != "public"
    sessions = (
        await db.scalars(
            select(RundownSession)
            .where(RundownSession.project_id == project_id)
            .order_by(RundownSession.planned_start_at.asc(), RundownSession.sort_order.asc())
        )
    ).all()
    return [await _hydrate_session(db, s, include_core_notes=include_core) for s in sessions]


async def create_session(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    payload: CreateRundownSessionRequest,
) -> RundownSessionOut:
    if not _can_edit_rundown_plan(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak memiliki izin menyusun rundown.",
            status_code=403,
        )
    start_utc = _as_utc(payload.planned_start_at)
    duration_sec = payload.planned_duration_minutes * 60
    end_utc = start_utc + timedelta(seconds=duration_sec)

    sess = RundownSession(
        project_id=ctx.project.id,
        title=payload.title.strip(),
        category=payload.category.value,
        sort_order=payload.sort_order,
        planned_start_at=start_utc,
        planned_end_at=end_utc,
        planned_duration_sec=duration_sec,
        public_notes=payload.public_notes,
        core_committee_notes=payload.core_committee_notes,
        leader_attendance_required=payload.leader_attendance_required,
        status="scheduled",
    )
    db.add(sess)
    await db.flush()
    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="rundown.session.create",
        resource_type="rundown_session",
        resource_id=sess.id,
    )
    await db.commit()
    await db.refresh(sess)
    return await _hydrate_session(db, sess)


async def update_session(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    session_id: uuid.UUID,
    payload: UpdateRundownSessionRequest,
) -> RundownSessionOut:
    if not _can_edit_rundown_plan(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak memiliki izin mengubah rundown.",
            status_code=403,
        )
    sess = await db.scalar(
        select(RundownSession).where(
            RundownSession.id == session_id,
            RundownSession.project_id == ctx.project.id,
        )
    )
    if sess is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Sesi rundown tidak ditemukan.",
            status_code=404,
        )
    if payload.expected_version is not None and payload.expected_version != sess.version:
        raise AppError(
            code=ErrorCode.VERSION_CONFLICT,
            message="Sesi rundown telah diperbarui pengguna lain.",
            status_code=409,
        )

    old_start = _as_utc(sess.planned_start_at)
    old_end = _as_utc(sess.planned_end_at)
    new_start = _as_utc(payload.planned_start_at) if payload.planned_start_at else old_start
    new_dur = (
        payload.planned_duration_minutes * 60
        if payload.planned_duration_minutes is not None
        else sess.planned_duration_sec
    )
    new_end = new_start + timedelta(seconds=new_dur)

    if new_start != old_start or new_end != old_end:
        db.add(
            ScheduleChangeLog(
                project_id=ctx.project.id,
                session_id=sess.id,
                old_start_at=old_start,
                new_start_at=new_start,
                old_end_at=old_end,
                new_end_at=new_end,
                shift_sec=int((new_start - old_start).total_seconds()),
                reason=(payload.reason or "Pembaruan jadwal sesi").strip(),
                changed_by=ctx.user.id,
            )
        )
        sess.planned_start_at = new_start
        sess.planned_end_at = new_end
        sess.planned_duration_sec = new_dur

    if payload.title is not None:
        sess.title = payload.title.strip()
    if payload.category is not None:
        sess.category = payload.category.value
    if payload.sort_order is not None:
        sess.sort_order = payload.sort_order
    if "public_notes" in payload.model_fields_set:
        sess.public_notes = payload.public_notes
    if "core_committee_notes" in payload.model_fields_set:
        sess.core_committee_notes = payload.core_committee_notes
    if payload.leader_attendance_required is not None:
        sess.leader_attendance_required = payload.leader_attendance_required

    sess.version += 1
    await db.commit()
    await db.refresh(sess)
    return await _hydrate_session(db, sess)


async def start_session(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    session_id: uuid.UUID,
) -> RundownSessionOut:
    """Start live session using authoritative server UTC time (Koorlap / Leader override)."""
    sess = await db.scalar(
        select(RundownSession).where(
            RundownSession.id == session_id,
            RundownSession.project_id == ctx.project.id,
        )
    )
    if sess is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Sesi rundown tidak ditemukan.",
            status_code=404,
        )
    if sess.status != "scheduled":
        raise AppError(
            code=ErrorCode.INVALID_STATE_TRANSITION,
            message="Hanya sesi berstatus scheduled yang dapat dimulai.",
            status_code=409,
        )

    active_live = await db.scalar(
        select(RundownSession).where(
            RundownSession.project_id == ctx.project.id,
            RundownSession.status == "live",
        )
    )
    if active_live is not None:
        raise AppError(
            code=ErrorCode.INVALID_STATE_TRANSITION,
            message="Masih ada sesi lain yang sedang berlangsung. Selesaikan terlebih dahulu.",
            status_code=409,
        )

    now = datetime.now(UTC)
    sess.status = "live"
    sess.actual_start_at = now
    sess.version += 1

    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="rundown.session.start",
        resource_type="rundown_session",
        resource_id=sess.id,
        summary={"role_override": ctx.role == ProjectRole.PROJECT_LEADER},
    )
    await db.commit()
    await db.refresh(sess)
    return await _hydrate_session(db, sess)


async def complete_session(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    session_id: uuid.UUID,
) -> RundownSessionOut:
    """Complete live session and deterministically compute F1 Delta (actual - planned)."""
    sess = await db.scalar(
        select(RundownSession).where(
            RundownSession.id == session_id,
            RundownSession.project_id == ctx.project.id,
        )
    )
    if sess is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Sesi rundown tidak ditemukan.",
            status_code=404,
        )
    if sess.status != "live" or sess.actual_start_at is None:
        raise AppError(
            code=ErrorCode.INVALID_STATE_TRANSITION,
            message="Hanya sesi yang sedang berlangsung yang dapat diselesaikan.",
            status_code=409,
        )

    now = datetime.now(UTC)
    actual_duration_sec = int((now - _as_utc(sess.actual_start_at)).total_seconds())
    delta_sec = actual_duration_sec - sess.planned_duration_sec

    sess.status = "completed"
    sess.actual_end_at = now
    sess.delta_sec = delta_sec
    sess.version += 1

    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="rundown.session.complete",
        resource_type="rundown_session",
        resource_id=sess.id,
        summary={"actual_duration_sec": actual_duration_sec, "delta_sec": delta_sec},
    )
    await db.commit()
    await db.refresh(sess)
    return await _hydrate_session(db, sess)


async def shift_schedule(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    session_id: uuid.UUID,
    payload: ShiftScheduleRequest,
) -> list[RundownSessionOut]:
    """Shift a scheduled session (and optionally all subsequent scheduled sessions)."""
    anchor = await db.scalar(
        select(RundownSession).where(
            RundownSession.id == session_id,
            RundownSession.project_id == ctx.project.id,
        )
    )
    if anchor is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Sesi rundown tidak ditemukan.",
            status_code=404,
        )

    shift_sec = payload.shift_minutes * 60
    delta = timedelta(seconds=shift_sec)

    if payload.apply_to_subsequent:
        targets = (
            await db.scalars(
                select(RundownSession)
                .where(
                    RundownSession.project_id == ctx.project.id,
                    RundownSession.status == "scheduled",
                    RundownSession.planned_start_at >= anchor.planned_start_at,
                )
                .order_by(RundownSession.planned_start_at.asc())
            )
        ).all()
    else:
        targets = [anchor]

    for sess in targets:
        old_start = _as_utc(sess.planned_start_at)
        old_end = _as_utc(sess.planned_end_at)
        sess.planned_start_at = old_start + delta
        sess.planned_end_at = old_end + delta
        sess.version += 1
        db.add(
            ScheduleChangeLog(
                project_id=ctx.project.id,
                session_id=sess.id,
                old_start_at=old_start,
                new_start_at=sess.planned_start_at,
                old_end_at=old_end,
                new_end_at=sess.planned_end_at,
                shift_sec=shift_sec,
                reason=payload.reason.strip(),
                changed_by=ctx.user.id,
            )
        )

    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="rundown.schedule.shift",
        resource_type="rundown_session",
        resource_id=anchor.id,
        summary={"shift_sec": shift_sec, "affected_sessions": len(targets)},
    )
    await db.commit()
    return [await _hydrate_session(db, s) for s in targets]


async def get_live_state(
    db: AsyncSession,
    *,
    project_id: uuid.UUID,
) -> dict[str, object]:
    """Server-authoritative Live Rundown state & Total Event Delta."""
    now = datetime.now(UTC)
    sessions = (
        await db.scalars(
            select(RundownSession)
            .where(RundownSession.project_id == project_id)
            .order_by(RundownSession.planned_start_at.asc())
        )
    ).all()

    completed_delta = sum(s.delta_sec or 0 for s in sessions if s.status == "completed")
    live_session = next((s for s in sessions if s.status == "live"), None)

    live_payload: dict[str, object] | None = None
    live_overtime_sec = 0
    if live_session is not None and live_session.actual_start_at is not None:
        elapsed_sec = max(0, int((now - _as_utc(live_session.actual_start_at)).total_seconds()))
        remaining_sec = live_session.planned_duration_sec - elapsed_sec
        live_overtime_sec = max(0, -remaining_sec)
        live_payload = {
            "session_id": str(live_session.id),
            "title": live_session.title,
            "planned_duration_sec": live_session.planned_duration_sec,
            "actual_start_at": _as_utc(live_session.actual_start_at).isoformat(),
            "elapsed_sec": elapsed_sec,
            "remaining_sec": max(0, remaining_sec),
            "overtime_sec": live_overtime_sec,
            "is_overtime": live_overtime_sec > 0,
        }

    total_event_delta_sec = completed_delta + live_overtime_sec
    return {
        "server_time_utc": now.isoformat().replace("+00:00", "Z"),
        "total_event_delta_sec": total_event_delta_sec,
        "status_indicator": (
            "ahead"
            if total_event_delta_sec < 0
            else ("delayed" if total_event_delta_sec > 0 else "on_time")
        ),
        "live_session": live_payload,
    }


async def upsert_readiness(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    session_id: uuid.UUID,
    payload: UpsertReadinessRequest,
) -> SessionReadiness:
    sess = await db.scalar(
        select(RundownSession).where(
            RundownSession.id == session_id,
            RundownSession.project_id == ctx.project.id,
        )
    )
    if sess is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Sesi rundown tidak ditemukan.",
            status_code=404,
        )
    existing = await db.scalar(
        select(SessionReadiness).where(
            SessionReadiness.session_id == session_id,
            SessionReadiness.division_id == payload.division_id,
        )
    )
    if existing is None:
        existing = SessionReadiness(
            project_id=ctx.project.id,
            session_id=session_id,
            division_id=payload.division_id,
            is_ready=payload.is_ready,
            notes=payload.notes,
            updated_by=ctx.user.id,
        )
        db.add(existing)
    else:
        existing.is_ready = payload.is_ready
        existing.notes = payload.notes
        existing.updated_by = ctx.user.id
    await db.commit()
    await db.refresh(existing)
    return existing


async def add_responsibility(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    session_id: uuid.UUID,
    payload: AddResponsibilityRequest,
) -> SessionResponsibility:
    if not _can_edit_rundown_plan(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak memiliki izin mengatur tanggung jawab teknis sesi.",
            status_code=403,
        )
    resp = SessionResponsibility(
        project_id=ctx.project.id,
        session_id=session_id,
        division_id=payload.division_id,
        pic_user_id=payload.pic_user_id,
        requirement_label=payload.requirement_label.strip(),
    )
    db.add(resp)
    await db.commit()
    await db.refresh(resp)
    return resp


async def list_change_logs(
    db: AsyncSession,
    *,
    project_id: uuid.UUID,
) -> list[ScheduleChangeLog]:
    return list(
        (
            await db.scalars(
                select(ScheduleChangeLog)
                .where(ScheduleChangeLog.project_id == project_id)
                .order_by(ScheduleChangeLog.created_at.desc())
                .limit(100)
            )
        ).all()
    )
