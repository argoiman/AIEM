import uuid
from datetime import datetime

from sqlalchemy import Boolean, DateTime, ForeignKey, Index, String, Text
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base, TimestampMixin, UUIDBinary, UUIDPrimaryKeyMixin, utc_now


class PubdokRequest(UUIDPrimaryKeyMixin, TimestampMixin, Base):
    """Creative Asset Tracker (README.md §18.1)."""

    __tablename__ = "pubdok_requests"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    requester_user_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    requester_division_id: Mapped[uuid.UUID | None] = mapped_column(
        UUIDBinary, ForeignKey("divisions.id", ondelete="SET NULL"), nullable=True
    )
    asset_type: Mapped[str] = mapped_column(String(64), nullable=False)
    title: Mapped[str] = mapped_column(String(200), nullable=False)
    description: Mapped[str | None] = mapped_column(Text, nullable=True)
    due_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    status: Mapped[str] = mapped_column(String(24), default="queued", nullable=False)
    result_url: Mapped[str | None] = mapped_column(String(512), nullable=True)

    __table_args__ = (Index("ix_pubdok_req_project_status", "project_id", "status"),)


class ShotListItem(UUIDPrimaryKeyMixin, TimestampMixin, Base):
    """Live Shot-List derived from Rundown Sessions (README.md §18.2)."""

    __tablename__ = "shot_list_items"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    rundown_session_id: Mapped[uuid.UUID | None] = mapped_column(
        UUIDBinary, ForeignKey("rundown_sessions.id", ondelete="SET NULL"), nullable=True
    )
    moment_title: Mapped[str] = mapped_column(String(200), nullable=False)
    shot_type: Mapped[str] = mapped_column(String(32), default="photo", nullable=False)
    is_captured: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    captured_by: Mapped[uuid.UUID | None] = mapped_column(
        UUIDBinary, ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    captured_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)

    __table_args__ = (Index("ix_shot_list_project_session", "project_id", "rundown_session_id"),)


class PublicationLink(UUIDPrimaryKeyMixin, Base):
    """Publication calendar and archived post/Drive links (README.md §18.3)."""

    __tablename__ = "publication_links"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    title: Mapped[str] = mapped_column(String(200), nullable=False)
    platform: Mapped[str] = mapped_column(String(64), nullable=False)
    scheduled_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    post_url: Mapped[str | None] = mapped_column(String(512), nullable=True)
    drive_folder_url: Mapped[str | None] = mapped_column(String(512), nullable=True)
    status: Mapped[str] = mapped_column(String(24), default="planned", nullable=False)
    created_by: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, nullable=False
    )
