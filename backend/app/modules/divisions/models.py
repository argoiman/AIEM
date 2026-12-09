import uuid
from datetime import datetime
from typing import Any

from sqlalchemy import JSON, Boolean, DateTime, ForeignKey, Index, String, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base, TimestampMixin, UUIDBinary, UUIDPrimaryKeyMixin, VersionMixin, utc_now


class Division(UUIDPrimaryKeyMixin, TimestampMixin, VersionMixin, Base):
    __tablename__ = "divisions"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary,
        ForeignKey("projects.id", ondelete="CASCADE"),
        nullable=False,
    )
    name: Mapped[str] = mapped_column(String(120), nullable=False)
    function_tags: Mapped[list[str]] = mapped_column(JSON, default=list, nullable=False)
    status: Mapped[str] = mapped_column(String(32), default="active", nullable=False)
    archived_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)

    __table_args__ = (Index("ix_divisions_project_status", "project_id", "status"),)


class DivisionModule(UUIDPrimaryKeyMixin, TimestampMixin, Base):
    __tablename__ = "division_modules"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary,
        ForeignKey("projects.id", ondelete="CASCADE"),
        nullable=False,
    )
    division_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary,
        ForeignKey("divisions.id", ondelete="CASCADE"),
        nullable=False,
    )
    module_key: Mapped[str] = mapped_column(String(64), nullable=False)
    is_enabled: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)

    __table_args__ = (
        UniqueConstraint("division_id", "module_key", name="uq_division_modules_div_key"),
        Index("ix_division_modules_project_div", "project_id", "division_id"),
    )


class DivisionStructureLog(UUIDPrimaryKeyMixin, Base):
    """Audit log for mid-project division changes (rename/merge/split/move_member)."""

    __tablename__ = "division_structure_logs"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary,
        ForeignKey("projects.id", ondelete="CASCADE"),
        nullable=False,
    )
    operation: Mapped[str] = mapped_column(String(32), nullable=False)
    actor_user_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary,
        ForeignKey("users.id", ondelete="RESTRICT"),
        nullable=False,
    )
    source_division_id: Mapped[uuid.UUID | None] = mapped_column(UUIDBinary, nullable=True)
    target_division_id: Mapped[uuid.UUID | None] = mapped_column(UUIDBinary, nullable=True)
    details_json: Mapped[dict[str, Any]] = mapped_column(JSON, default=dict, nullable=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, nullable=False
    )

    __table_args__ = (Index("ix_div_struct_logs_project_created", "project_id", "created_at"),)
