import uuid
from datetime import datetime

from sqlalchemy import JSON, Boolean, DateTime, ForeignKey, Index, Integer, String, Text
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base, TimestampMixin, UUIDBinary, UUIDPrimaryKeyMixin, VersionMixin


class MeetingNote(UUIDPrimaryKeyMixin, TimestampMixin, VersionMixin, Base):
    """Templated Meeting Notes (v1.1 — no audio upload, no AI minutes)."""

    __tablename__ = "meeting_notes"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    division_id: Mapped[uuid.UUID | None] = mapped_column(
        UUIDBinary, ForeignKey("divisions.id", ondelete="SET NULL"), nullable=True
    )
    note_type: Mapped[str] = mapped_column(String(32), nullable=False)
    title: Mapped[str] = mapped_column(String(200), nullable=False)
    meeting_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    location_or_link: Mapped[str | None] = mapped_column(String(255), nullable=True)
    agenda_json: Mapped[list[str]] = mapped_column(JSON, default=list, nullable=False)
    follow_up_notes: Mapped[str | None] = mapped_column(Text, nullable=True)
    visibility: Mapped[str] = mapped_column(String(32), default="all_committee", nullable=False)
    status: Mapped[str] = mapped_column(String(24), default="draft", nullable=False)
    author_user_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    published_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)

    __table_args__ = (
        Index("ix_meeting_notes_project_created", "project_id", "created_at"),
        Index("ix_meeting_notes_project_type", "project_id", "note_type", "status"),
    )


class MeetingAttendee(UUIDPrimaryKeyMixin, Base):
    __tablename__ = "meeting_attendees"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    note_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("meeting_notes.id", ondelete="CASCADE"), nullable=False
    )
    user_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    attendance_status: Mapped[str] = mapped_column(String(24), default="present", nullable=False)

    __table_args__ = (Index("ix_meeting_attendees_note", "note_id"),)


class MeetingNoteSection(UUIDPrimaryKeyMixin, Base):
    __tablename__ = "meeting_note_sections"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    note_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("meeting_notes.id", ondelete="CASCADE"), nullable=False
    )
    division_id: Mapped[uuid.UUID | None] = mapped_column(
        UUIDBinary, ForeignKey("divisions.id", ondelete="SET NULL"), nullable=True
    )
    section_type: Mapped[str] = mapped_column(
        String(32), default="division_discussion", nullable=False
    )
    title: Mapped[str] = mapped_column(String(200), nullable=False)
    content: Mapped[str] = mapped_column(Text, nullable=False)
    sort_order: Mapped[int] = mapped_column(Integer, default=0, nullable=False)

    __table_args__ = (Index("ix_meeting_sections_note_div", "note_id", "division_id"),)


class MeetingDecision(UUIDPrimaryKeyMixin, Base):
    __tablename__ = "meeting_decisions"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    note_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("meeting_notes.id", ondelete="CASCADE"), nullable=False
    )
    decision_number: Mapped[int] = mapped_column(Integer, nullable=False)
    content: Mapped[str] = mapped_column(Text, nullable=False)
    division_id: Mapped[uuid.UUID | None] = mapped_column(
        UUIDBinary, ForeignKey("divisions.id", ondelete="SET NULL"), nullable=True
    )

    __table_args__ = (Index("ix_meeting_decisions_note", "note_id", "decision_number"),)


class MeetingActionItem(UUIDPrimaryKeyMixin, TimestampMixin, Base):
    __tablename__ = "meeting_action_items"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    note_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("meeting_notes.id", ondelete="CASCADE"), nullable=False
    )
    description: Mapped[str] = mapped_column(String(255), nullable=False)
    division_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("divisions.id", ondelete="RESTRICT"), nullable=False
    )
    pic_user_id: Mapped[uuid.UUID | None] = mapped_column(
        UUIDBinary, ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    due_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    task_id: Mapped[uuid.UUID | None] = mapped_column(
        UUIDBinary, ForeignKey("tasks.id", ondelete="SET NULL"), nullable=True
    )
    has_drift: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)

    __table_args__ = (Index("ix_meeting_action_items_note_div", "note_id", "division_id"),)
