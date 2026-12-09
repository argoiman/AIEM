import uuid
from datetime import datetime

from sqlalchemy import DateTime, ForeignKey, Index, String, Text, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base, UUIDBinary, UUIDPrimaryKeyMixin, utc_now


class ChatRoom(UUIDPrimaryKeyMixin, Base):
    """Five structured communication room types (README.md §10.2 & §40 Tahap 12)."""

    __tablename__ = "chat_rooms"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    room_type: Mapped[str] = mapped_column(String(32), nullable=False)
    name: Mapped[str] = mapped_column(String(160), nullable=False)
    division_id: Mapped[uuid.UUID | None] = mapped_column(
        UUIDBinary, ForeignKey("divisions.id", ondelete="SET NULL"), nullable=True
    )
    created_by: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, nullable=False
    )

    __table_args__ = (Index("ix_chat_rooms_project_type", "project_id", "room_type"),)


class ChatRoomMember(UUIDPrimaryKeyMixin, Base):
    __tablename__ = "chat_room_members"

    room_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("chat_rooms.id", ondelete="CASCADE"), nullable=False
    )
    user_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    joined_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, nullable=False
    )

    __table_args__ = (
        UniqueConstraint("room_id", "user_id", name="uq_chat_room_members_pair"),
    )


class ChatMessage(UUIDPrimaryKeyMixin, Base):
    __tablename__ = "chat_messages"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    room_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("chat_rooms.id", ondelete="CASCADE"), nullable=False
    )
    sender_user_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    content: Mapped[str] = mapped_column(Text, nullable=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, nullable=False
    )

    __table_args__ = (Index("ix_chat_messages_room_created", "room_id", "created_at", "id"),)
