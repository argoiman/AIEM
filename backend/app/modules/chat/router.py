import uuid
from enum import StrEnum

from fastapi import APIRouter, Depends, Query, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext, get_project_context
from app.api.v1.ws import ws_manager
from app.core.errors import AppError, ErrorCode
from app.core.permissions import ProjectRole
from app.core.schemas import ok
from app.db.session import get_db
from app.modules.auth.models import User
from app.modules.chat.models import ChatMessage, ChatRoom, ChatRoomMember

router = APIRouter(prefix="/projects/{project_id}/communications", tags=["Chat & Communications"])


class RoomType(StrEnum):
    ALL_COMMITTEE = "all_committee"
    BPH_COORDINATORS = "bph_coordinators"
    DIVISION_INTERNAL = "division_internal"
    DIRECT_COORDINATOR = "direct_coordinator"
    EMERGENCY_BROADCAST = "emergency_broadcast"


class CreateRoomRequest(BaseModel):
    room_type: RoomType
    name: str = Field(min_length=2, max_length=160)
    division_id: uuid.UUID | None = None
    member_user_ids: list[uuid.UUID] = Field(default_factory=list)


class SendMessageRequest(BaseModel):
    content: str = Field(min_length=1, max_length=4000)


async def _can_access_room(db: AsyncSession, ctx: ProjectContext, room: ChatRoom) -> bool:
    if ctx.role == ProjectRole.PROJECT_LEADER:
        return True
    if room.room_type in {RoomType.ALL_COMMITTEE.value, RoomType.EMERGENCY_BROADCAST.value}:
        return True
    if room.room_type == RoomType.BPH_COORDINATORS.value:
        return ctx.role in {ProjectRole.FIELD_COORDINATOR, ProjectRole.DIVISION_COORDINATOR}
    if room.room_type == RoomType.DIVISION_INTERNAL.value:
        return ctx.division_id is not None and ctx.division_id == room.division_id
    if room.room_type == RoomType.DIRECT_COORDINATOR.value:
        member = await db.scalar(
            select(ChatRoomMember).where(
                ChatRoomMember.room_id == room.id,
                ChatRoomMember.user_id == ctx.user.id,
            )
        )
        return member is not None
    return False


@router.get("/rooms")
async def list_rooms(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    rooms = (
        await db.scalars(
            select(ChatRoom)
            .where(ChatRoom.project_id == ctx.project.id)
            .order_by(ChatRoom.created_at.asc())
        )
    ).all()
    visible = [r for r in rooms if await _can_access_room(db, ctx, r)]
    return ok(
        [
            {
                "id": str(r.id),
                "room_type": r.room_type,
                "name": r.name,
                "division_id": str(r.division_id) if r.division_id else None,
            }
            for r in visible
        ]
    )


@router.post("/rooms", status_code=status.HTTP_201_CREATED)
async def create_room(
    body: CreateRoomRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    if body.room_type == RoomType.DIVISION_INTERNAL and body.division_id is None:
        raise AppError(
            code=ErrorCode.VALIDATION_ERROR,
            message="division_id wajib untuk ruang komunikasi internal divisi.",
            status_code=400,
        )
    room = ChatRoom(
        project_id=ctx.project.id,
        room_type=body.room_type.value,
        name=body.name.strip(),
        division_id=body.division_id,
        created_by=ctx.user.id,
    )
    db.add(room)
    await db.flush()

    member_ids = set(body.member_user_ids)
    member_ids.add(ctx.user.id)
    for uid in member_ids:
        db.add(ChatRoomMember(room_id=room.id, user_id=uid))

    await db.commit()
    await db.refresh(room)
    return ok({"id": str(room.id), "room_type": room.room_type, "name": room.name})


@router.get("/rooms/{room_id}/messages")
async def list_messages(
    room_id: uuid.UUID,
    limit: int = Query(default=50, ge=1, le=100),
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    room = await db.scalar(
        select(ChatRoom).where(ChatRoom.id == room_id, ChatRoom.project_id == ctx.project.id)
    )
    if room is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Ruang komunikasi tidak ditemukan.",
            status_code=404,
        )
    if not await _can_access_room(db, ctx, room):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak memiliki akses ke ruang komunikasi ini.",
            status_code=403,
        )
    msgs = (
        await db.scalars(
            select(ChatMessage)
            .where(ChatMessage.room_id == room.id)
            .order_by(ChatMessage.created_at.desc(), ChatMessage.id.desc())
            .limit(limit)
        )
    ).all()
    sender_ids = {m.sender_user_id for m in msgs}
    sender_names: dict[uuid.UUID, str] = {}
    if sender_ids:
        rows = (await db.execute(select(User.id, User.full_name).where(User.id.in_(sender_ids)))).all()
        sender_names = {uid: name for uid, name in rows}
    return ok(
        [
            {
                "id": str(m.id),
                "room_id": str(m.room_id),
                "room_type": room.room_type,
                "division_id": str(room.division_id) if room.division_id else None,
                "sender_user_id": str(m.sender_user_id),
                "sender_name": sender_names.get(m.sender_user_id, "Panitia"),
                "content": m.content,
                "created_at": m.created_at.isoformat(),
            }
            for m in reversed(msgs)
        ]
    )


@router.post("/rooms/{room_id}/messages", status_code=status.HTTP_201_CREATED)
async def send_message(
    room_id: uuid.UUID,
    body: SendMessageRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    room = await db.scalar(
        select(ChatRoom).where(ChatRoom.id == room_id, ChatRoom.project_id == ctx.project.id)
    )
    if room is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Ruang komunikasi tidak ditemukan.",
            status_code=404,
        )
    if not await _can_access_room(db, ctx, room):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak memiliki izin mengirim pesan ke ruang ini.",
            status_code=403,
        )
    msg = ChatMessage(
        project_id=ctx.project.id,
        room_id=room.id,
        sender_user_id=ctx.user.id,
        content=body.content.strip(),
    )
    db.add(msg)
    await db.commit()
    await db.refresh(msg)
    payload = {
        "id": str(msg.id),
        "room_id": str(msg.room_id),
        "room_type": room.room_type,
        "division_id": str(room.division_id) if room.division_id else None,
        "sender_user_id": str(msg.sender_user_id),
        "sender_name": ctx.user.full_name,
        "content": msg.content,
        "created_at": msg.created_at.isoformat(),
    }
    await ws_manager.broadcast_event(
        project_id=ctx.project.id,
        event_type="chat.message.created",
        resource_type="chat_message",
        resource_id=str(msg.id),
        version=1,
        data=payload,
    )
    return ok(payload)
