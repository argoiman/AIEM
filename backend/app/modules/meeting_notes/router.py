import uuid

from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext, require_permission
from app.core.permissions import Permission
from app.core.schemas import ok
from app.db.session import get_db
from app.modules.meeting_notes import service
from app.modules.meeting_notes.schemas import (
    CreateMeetingNoteRequest,
    PublishMeetingNoteRequest,
    UpdateActionItemRequest,
    UpdateMeetingNoteRequest,
)

router = APIRouter(prefix="/projects/{project_id}", tags=["Meeting Notes (v1.1)"])


@router.get("/note-templates")
async def list_note_templates(
    _: ProjectContext = Depends(require_permission(Permission.MEETING_NOTE_READ)),
) -> dict[str, object]:
    return ok(service.NOTE_TEMPLATES)


@router.get("/meeting-notes")
async def list_notes(
    note_type: str | None = Query(default=None),
    ctx: ProjectContext = Depends(require_permission(Permission.MEETING_NOTE_READ)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    notes = await service.list_meeting_notes(db, ctx=ctx, note_type=note_type)
    return ok([n.model_dump(mode="json") for n in notes])


@router.post("/meeting-notes", status_code=status.HTTP_201_CREATED)
async def create_note(
    body: CreateMeetingNoteRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.MEETING_NOTE_WRITE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    note = await service.create_meeting_note(db, ctx=ctx, payload=body)
    return ok(note.model_dump(mode="json"))


@router.get("/meeting-notes/{note_id}")
async def get_note(
    note_id: uuid.UUID,
    ctx: ProjectContext = Depends(require_permission(Permission.MEETING_NOTE_READ)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    note = await service.get_meeting_note(db, ctx=ctx, note_id=note_id)
    return ok(note.model_dump(mode="json"))


@router.patch("/meeting-notes/{note_id}")
async def update_note(
    note_id: uuid.UUID,
    body: UpdateMeetingNoteRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.MEETING_NOTE_WRITE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    note = await service.update_meeting_note(db, ctx=ctx, note_id=note_id, payload=body)
    return ok(note.model_dump(mode="json"))


@router.post("/meeting-notes/{note_id}/publish")
async def publish_note(
    note_id: uuid.UUID,
    body: PublishMeetingNoteRequest | None = None,
    ctx: ProjectContext = Depends(require_permission(Permission.MEETING_NOTE_WRITE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    auto_convert = body.auto_convert_action_items if body is not None else True
    note = await service.publish_meeting_note(
        db, ctx=ctx, note_id=note_id, auto_convert_action_items=auto_convert
    )
    return ok(note.model_dump(mode="json"))


@router.post("/meeting-notes/{note_id}/action-items/{action_item_id}/convert-task")
async def convert_action_item(
    note_id: uuid.UUID,
    action_item_id: uuid.UUID,
    ctx: ProjectContext = Depends(require_permission(Permission.MEETING_NOTE_WRITE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    item = await service.convert_action_item_to_task(
        db, ctx=ctx, note_id=note_id, action_item_id=action_item_id
    )
    return ok(item.model_dump(mode="json"))


@router.patch("/meeting-notes/{note_id}/action-items/{action_item_id}")
async def update_action_item(
    note_id: uuid.UUID,
    action_item_id: uuid.UUID,
    body: UpdateActionItemRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.MEETING_NOTE_WRITE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    item = await service.update_action_item(
        db, ctx=ctx, note_id=note_id, action_item_id=action_item_id, payload=body
    )
    return ok(item.model_dump(mode="json"))


@router.get("/divisions/{division_id}/meeting-notes")
async def list_division_notes(
    division_id: uuid.UUID,
    ctx: ProjectContext = Depends(require_permission(Permission.MEETING_NOTE_READ)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    notes = await service.list_division_meeting_notes(db, ctx=ctx, division_id=division_id)
    return ok([n.model_dump(mode="json") for n in notes])
