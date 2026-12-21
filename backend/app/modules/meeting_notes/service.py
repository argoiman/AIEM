import uuid
from datetime import UTC, datetime

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext
from app.core.errors import AppError, ErrorCode
from app.core.permissions import ModuleKey, ProjectRole
from app.modules.audit.service import record_audit
from app.modules.meeting_notes.models import (
    MeetingActionItem,
    MeetingAttendee,
    MeetingDecision,
    MeetingNote,
    MeetingNoteSection,
)
from app.modules.meeting_notes.schemas import (
    ActionItemOut,
    CreateMeetingNoteRequest,
    MeetingNoteOut,
    NoteType,
    NoteVisibility,
    UpdateActionItemRequest,
    UpdateMeetingNoteRequest,
)
from app.modules.tasks.models import Task, TaskAssignment
from app.modules.tasks.schemas import TaskPriority, TaskStatus

NOTE_TEMPLATES = [
    {
        "note_type": NoteType.PLENO.value,
        "name": "Rapat Pleno / Umum",
        "default_visibility": NoteVisibility.ALL_COMMITTEE.value,
        "required_blocks": ["info", "attendees", "decisions", "action_items"],
        "optional_blocks": ["agenda", "division_discussions", "follow_up"],
    },
    {
        "note_type": NoteType.COORDINATION.value,
        "name": "Rapat Koordinasi (Ketua + Koordinator)",
        "default_visibility": NoteVisibility.COORDINATORS_ONLY.value,
        "required_blocks": ["info", "attendees", "decisions", "action_items"],
        "optional_blocks": ["agenda", "division_discussions", "follow_up"],
    },
    {
        "note_type": NoteType.DIVISION_INTERNAL.value,
        "name": "Rapat Internal Divisi",
        "default_visibility": NoteVisibility.DIVISION_ONLY.value,
        "required_blocks": ["info", "attendees", "decisions", "action_items"],
        "optional_blocks": ["agenda", "follow_up"],
    },
    {
        "note_type": NoteType.EVALUATION.value,
        "name": "Catatan Evaluasi (Pasca-Acara / Pasca-Sesi)",
        "default_visibility": NoteVisibility.ALL_COMMITTEE.value,
        "required_blocks": ["info", "attendees", "decisions", "action_items"],
        "optional_blocks": ["division_discussions", "follow_up"],
    },
]


def _default_visibility(note_type: NoteType) -> NoteVisibility:
    if note_type == NoteType.COORDINATION:
        return NoteVisibility.COORDINATORS_ONLY
    if note_type == NoteType.DIVISION_INTERNAL:
        return NoteVisibility.DIVISION_ONLY
    return NoteVisibility.ALL_COMMITTEE


def _can_read_full_note(ctx: ProjectContext, note: MeetingNote) -> bool:
    if ctx.role == ProjectRole.PROJECT_LEADER:
        return True
    if note.visibility == NoteVisibility.ALL_COMMITTEE.value:
        return True
    if note.visibility == NoteVisibility.COORDINATORS_ONLY.value:
        return ctx.role in {ProjectRole.FIELD_COORDINATOR, ProjectRole.DIVISION_COORDINATOR}
    if note.visibility == NoteVisibility.DIVISION_ONLY.value:
        return ctx.division_id is not None and ctx.division_id == note.division_id
    return False


async def _hydrate_note(
    db: AsyncSession,
    note: MeetingNote,
    *,
    filter_division_id: uuid.UUID | None = None,
) -> MeetingNoteOut:
    attendees = (
        await db.scalars(select(MeetingAttendee).where(MeetingAttendee.note_id == note.id))
    ).all()
    sec_stmt = select(MeetingNoteSection).where(MeetingNoteSection.note_id == note.id)
    dec_stmt = select(MeetingDecision).where(MeetingDecision.note_id == note.id)
    act_stmt = select(MeetingActionItem).where(MeetingActionItem.note_id == note.id)

    if filter_division_id is not None:
        sec_stmt = sec_stmt.where(MeetingNoteSection.division_id == filter_division_id)
        dec_stmt = dec_stmt.where(
            (MeetingDecision.division_id == filter_division_id)
            | (MeetingDecision.division_id.is_(None))
        )
        act_stmt = act_stmt.where(MeetingActionItem.division_id == filter_division_id)

    sections = (await db.scalars(sec_stmt.order_by(MeetingNoteSection.sort_order.asc()))).all()
    decisions = (await db.scalars(dec_stmt.order_by(MeetingDecision.decision_number.asc()))).all()
    actions = (await db.scalars(act_stmt.order_by(MeetingActionItem.created_at.asc()))).all()

    return MeetingNoteOut(
        id=note.id,
        project_id=note.project_id,
        division_id=note.division_id,
        note_type=note.note_type,
        title=note.title,
        meeting_at=note.meeting_at,
        location_or_link=note.location_or_link,
        agenda=list(note.agenda_json or []),
        follow_up_notes=note.follow_up_notes,
        visibility=note.visibility,
        status=note.status,
        version=note.version,
        author_user_id=note.author_user_id,
        published_at=note.published_at,
        attendees=[
            {"user_id": str(a.user_id), "attendance_status": a.attendance_status}
            for a in attendees
        ],
        sections=[
            {
                "id": str(s.id),
                "division_id": str(s.division_id) if s.division_id else None,
                "section_type": s.section_type,
                "title": s.title,
                "content": s.content,
            }
            for s in sections
        ],
        decisions=[
            {
                "id": str(d.id),
                "decision_number": d.decision_number,
                "content": d.content,
                "division_id": str(d.division_id) if d.division_id else None,
            }
            for d in decisions
        ],
        action_items=[ActionItemOut.model_validate(a) for a in actions],
        created_at=note.created_at,
        updated_at=note.updated_at,
    )


async def create_meeting_note(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    payload: CreateMeetingNoteRequest,
) -> MeetingNoteOut:
    division_id = payload.division_id
    if payload.note_type in {NoteType.PLENO, NoteType.COORDINATION}:
        is_secretary = ModuleKey.DOCUMENTS_LETTERS in ctx.enabled_modules
        if ctx.role != ProjectRole.PROJECT_LEADER and not is_secretary:
            raise AppError(
                code=ErrorCode.PERMISSION_DENIED,
                message=(
                    "Hanya Sekretaris atau Ketua Pelaksana yang dapat membuat "
                    "catatan rapat pleno atau koordinasi."
                ),
                status_code=403,
            )
    elif payload.note_type == NoteType.DIVISION_INTERNAL:
        division_id = division_id or ctx.division_id
        if division_id is None:
            raise AppError(
                code=ErrorCode.VALIDATION_ERROR,
                message="division_id wajib untuk catatan rapat internal divisi.",
                status_code=400,
            )
        if ctx.role != ProjectRole.PROJECT_LEADER and ctx.division_id != division_id:
            raise AppError(
                code=ErrorCode.PERMISSION_DENIED,
                message="Anda hanya dapat membuat catatan internal untuk divisi Anda.",
                status_code=403,
            )

    visibility = payload.visibility or _default_visibility(payload.note_type)
    note = MeetingNote(
        project_id=ctx.project.id,
        division_id=division_id,
        note_type=payload.note_type.value,
        title=payload.title.strip(),
        meeting_at=payload.meeting_at,
        location_or_link=payload.location_or_link,
        agenda_json=payload.agenda,
        follow_up_notes=payload.follow_up_notes,
        visibility=visibility.value,
        status="draft",
        author_user_id=ctx.user.id,
    )
    db.add(note)
    await db.flush()

    for att in payload.attendees:
        db.add(
            MeetingAttendee(
                project_id=ctx.project.id,
                note_id=note.id,
                user_id=att.user_id,
                attendance_status=att.attendance_status.value,
            )
        )
    for sec in payload.sections:
        db.add(
            MeetingNoteSection(
                project_id=ctx.project.id,
                note_id=note.id,
                division_id=sec.division_id,
                section_type=sec.section_type,
                title=sec.title.strip(),
                content=sec.content,
                sort_order=sec.sort_order,
            )
        )
    for dec in payload.decisions:
        db.add(
            MeetingDecision(
                project_id=ctx.project.id,
                note_id=note.id,
                decision_number=dec.decision_number,
                content=dec.content,
                division_id=dec.division_id,
            )
        )
    for act in payload.action_items:
        db.add(
            MeetingActionItem(
                project_id=ctx.project.id,
                note_id=note.id,
                description=act.description.strip(),
                division_id=act.division_id,
                pic_user_id=act.pic_user_id,
                due_at=act.due_at,
            )
        )

    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="meeting_note.create",
        resource_type="meeting_note",
        resource_id=note.id,
        summary={"note_type": note.note_type, "visibility": note.visibility},
    )
    await db.commit()
    await db.refresh(note)
    return await _hydrate_note(db, note)


async def list_meeting_notes(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    note_type: str | None = None,
) -> list[MeetingNoteOut]:
    stmt = select(MeetingNote).where(MeetingNote.project_id == ctx.project.id)
    if note_type:
        stmt = stmt.where(MeetingNote.note_type == note_type)
    stmt = stmt.order_by(MeetingNote.meeting_at.desc())
    notes = (await db.scalars(stmt)).all()
    visible = [n for n in notes if _can_read_full_note(ctx, n)]
    return [await _hydrate_note(db, n) for n in visible]


async def get_meeting_note(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    note_id: uuid.UUID,
) -> MeetingNoteOut:
    note = await db.scalar(
        select(MeetingNote).where(
            MeetingNote.id == note_id,
            MeetingNote.project_id == ctx.project.id,
        )
    )
    if note is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Catatan rapat tidak ditemukan.",
            status_code=404,
        )
    if not _can_read_full_note(ctx, note):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak memiliki akses membaca catatan rapat ini.",
            status_code=403,
        )
    return await _hydrate_note(db, note)


async def list_division_meeting_notes(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    division_id: uuid.UUID,
) -> list[MeetingNoteOut]:
    """Per-division view (README §13.4): internal notes + relevant slices of published notes."""
    if ctx.role != ProjectRole.PROJECT_LEADER and ctx.division_id != division_id:
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda hanya dapat melihat catatan rapat divisi Anda sendiri.",
            status_code=403,
        )

    stmt = (
        select(MeetingNote)
        .where(MeetingNote.project_id == ctx.project.id)
        .order_by(MeetingNote.meeting_at.desc())
    )
    notes = (await db.scalars(stmt)).all()
    results: list[MeetingNoteOut] = []
    for n in notes:
        if n.note_type == NoteType.DIVISION_INTERNAL.value:
            if n.division_id == division_id:
                results.append(await _hydrate_note(db, n))
        elif n.status == "published":
            results.append(await _hydrate_note(db, n, filter_division_id=division_id))
    return results


async def update_meeting_note(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    note_id: uuid.UUID,
    payload: UpdateMeetingNoteRequest,
) -> MeetingNoteOut:
    note = await db.scalar(
        select(MeetingNote).where(
            MeetingNote.id == note_id,
            MeetingNote.project_id == ctx.project.id,
        )
    )
    if note is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Catatan rapat tidak ditemukan.",
            status_code=404,
        )
    if not _can_read_full_note(ctx, note):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak memiliki akses mengubah catatan rapat ini.",
            status_code=403,
        )
    if payload.title is not None:
        note.title = payload.title.strip()
    if "location_or_link" in payload.model_fields_set:
        note.location_or_link = payload.location_or_link
    if payload.agenda is not None:
        note.agenda_json = payload.agenda
    if "follow_up_notes" in payload.model_fields_set:
        note.follow_up_notes = payload.follow_up_notes
    note.version += 1

    await db.commit()
    await db.refresh(note)
    return await _hydrate_note(db, note)


async def _convert_action_item_in_tx(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    action_item: MeetingActionItem,
) -> uuid.UUID:
    """Idempotent conversion of a MeetingActionItem into a Task (never duplicates)."""
    if action_item.task_id is not None:
        return action_item.task_id

    task = Task(
        project_id=ctx.project.id,
        division_id=action_item.division_id,
        title=action_item.description,
        priority=TaskPriority.MEDIUM.value,
        status=TaskStatus.TODO.value,
        due_at=action_item.due_at,
        source_type="meeting_note",
        source_id=action_item.note_id,
        created_by=ctx.user.id,
    )
    db.add(task)
    await db.flush()

    if action_item.pic_user_id is not None:
        db.add(
            TaskAssignment(
                project_id=ctx.project.id,
                task_id=task.id,
                user_id=action_item.pic_user_id,
            )
        )

    action_item.task_id = task.id
    action_item.has_drift = False
    return task.id


async def publish_meeting_note(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    note_id: uuid.UUID,
    auto_convert_action_items: bool = True,
) -> MeetingNoteOut:
    note = await db.scalar(
        select(MeetingNote).where(
            MeetingNote.id == note_id,
            MeetingNote.project_id == ctx.project.id,
        )
    )
    if note is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Catatan rapat tidak ditemukan.",
            status_code=404,
        )
    if not _can_read_full_note(ctx, note):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak memiliki akses menerbitkan catatan rapat ini.",
            status_code=403,
        )

    note.status = "published"
    note.published_at = datetime.now(UTC)
    note.version += 1

    if auto_convert_action_items:
        items = (
            await db.scalars(
                select(MeetingActionItem).where(
                    MeetingActionItem.note_id == note.id,
                    MeetingActionItem.task_id.is_(None),
                )
            )
        ).all()
        for item in items:
            await _convert_action_item_in_tx(db, ctx=ctx, action_item=item)

    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="meeting_note.publish",
        resource_type="meeting_note",
        resource_id=note.id,
        summary={"auto_convert": auto_convert_action_items, "version": note.version},
    )
    await db.commit()
    await db.refresh(note)
    return await _hydrate_note(db, note)


async def convert_action_item_to_task(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    note_id: uuid.UUID,
    action_item_id: uuid.UUID,
) -> ActionItemOut:
    item = await db.scalar(
        select(MeetingActionItem).where(
            MeetingActionItem.id == action_item_id,
            MeetingActionItem.note_id == note_id,
            MeetingActionItem.project_id == ctx.project.id,
        )
    )
    if item is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Action item tidak ditemukan.",
            status_code=404,
        )
    await _convert_action_item_in_tx(db, ctx=ctx, action_item=item)
    await db.commit()
    await db.refresh(item)
    return ActionItemOut.model_validate(item)


async def update_action_item(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    note_id: uuid.UUID,
    action_item_id: uuid.UUID,
    payload: UpdateActionItemRequest,
) -> ActionItemOut:
    """Editing an already-converted action item marks has_drift=True without overwriting task."""
    item = await db.scalar(
        select(MeetingActionItem).where(
            MeetingActionItem.id == action_item_id,
            MeetingActionItem.note_id == note_id,
            MeetingActionItem.project_id == ctx.project.id,
        )
    )
    if item is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Action item tidak ditemukan.",
            status_code=404,
        )
    if payload.description is not None:
        item.description = payload.description.strip()
    if "pic_user_id" in payload.model_fields_set:
        item.pic_user_id = payload.pic_user_id
    if "due_at" in payload.model_fields_set:
        item.due_at = payload.due_at

    # README §13.3: Never overwrite a converted division task; flag drift for manual review
    if item.task_id is not None:
        item.has_drift = True

    await db.commit()
    await db.refresh(item)
    return ActionItemOut.model_validate(item)
