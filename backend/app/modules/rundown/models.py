import uuid
from datetime import datetime

from sqlalchemy import Boolean, DateTime, ForeignKey, Index, Integer, String, Text, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base, TimestampMixin, UUIDBinary, UUIDPrimaryKeyMixin, VersionMixin, utc_now


class RundownSession(UUIDPrimaryKeyMixin, TimestampMixin, VersionMixin, Base):
    """Two-layer Rundown Session with server-computed F1 Delta Timing (README.md §17 & §23)."""

    __tablename__ = "rundown_sessions"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    title: Mapped[str] = mapped_column(String(200), nullable=False)
    category: Mapped[str] = mapped_column(String(32), default="other", nullable=False)
    sort_order: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    planned_start_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    planned_end_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    planned_duration_sec: Mapped[int] = mapped_column(Integer, nullable=False)
    public_notes: Mapped[str | None] = mapped_column(Text, nullable=True)
    core_committee_notes: Mapped[str | None] = mapped_column(Text, nullable=True)
    leader_attendance_required: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    actual_start_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    actual_end_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    delta_sec: Mapped[int | None] = mapped_column(Integer, nullable=True)
    status: Mapped[str] = mapped_column(String(24), default="scheduled", nullable=False)

    __table_args__ = (
        Index("ix_rundown_sessions_project_start", "project_id", "planned_start_at"),
        Index("ix_rundown_sessions_project_status", "project_id", "status"),
    )


class SessionResponsibility(UUIDPrimaryKeyMixin, Base):
    __tablename__ = "session_responsibilities"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    session_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("rundown_sessions.id", ondelete="CASCADE"), nullable=False
    )
    division_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("divisions.id", ondelete="CASCADE"), nullable=False
    )
    pic_user_id: Mapped[uuid.UUID | None] = mapped_column(
        UUIDBinary, ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    requirement_label: Mapped[str] = mapped_column(String(120), nullable=False)

    __table_args__ = (Index("ix_session_resp_session", "session_id"),)


class SessionReadiness(UUIDPrimaryKeyMixin, Base):
    __tablename__ = "session_readiness"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    session_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("rundown_sessions.id", ondelete="CASCADE"), nullable=False
    )
    division_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("divisions.id", ondelete="CASCADE"), nullable=False
    )
    is_ready: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    notes: Mapped[str | None] = mapped_column(Text, nullable=True)
    updated_by: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now, nullable=False
    )

    __table_args__ = (
        UniqueConstraint("session_id", "division_id", name="uq_session_readiness_session_div"),
    )


class ScheduleChangeLog(UUIDPrimaryKeyMixin, Base):
    """Audit log for planned and live schedule shifts (README.md §23.6)."""

    __tablename__ = "schedule_change_logs"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    session_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("rundown_sessions.id", ondelete="CASCADE"), nullable=False
    )
    old_start_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    new_start_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    old_end_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    new_end_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    shift_sec: Mapped[int] = mapped_column(Integer, nullable=False)
    reason: Mapped[str] = mapped_column(String(255), nullable=False)
    changed_by: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, nullable=False
    )

    __table_args__ = (Index("ix_schedule_logs_project_created", "project_id", "created_at"),)
