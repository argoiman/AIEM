import uuid
from datetime import datetime
from typing import Any

from sqlalchemy import JSON, DateTime, ForeignKey, Index, String
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base, UUIDBinary, UUIDPrimaryKeyMixin, utc_now


class AuditLog(UUIDPrimaryKeyMixin, Base):
    """Append-only audit trail. Always records real actor_user_id even in simulation mode."""

    __tablename__ = "audit_logs"

    project_id: Mapped[uuid.UUID | None] = mapped_column(
        UUIDBinary,
        ForeignKey("projects.id", ondelete="SET NULL"),
        nullable=True,
    )
    actor_user_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary,
        ForeignKey("users.id", ondelete="RESTRICT"),
        nullable=False,
    )
    simulated_role: Mapped[str | None] = mapped_column(String(32), nullable=True)
    action: Mapped[str] = mapped_column(String(100), nullable=False)
    resource_type: Mapped[str] = mapped_column(String(64), nullable=False)
    resource_id: Mapped[str | None] = mapped_column(String(64), nullable=True)
    summary_json: Mapped[dict[str, Any]] = mapped_column(JSON, default=dict, nullable=False)
    request_id: Mapped[str] = mapped_column(String(64), default="-", nullable=False)
    source: Mapped[str] = mapped_column(String(32), default="api", nullable=False)
    result: Mapped[str] = mapped_column(String(32), default="success", nullable=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, nullable=False
    )

    __table_args__ = (
        Index("ix_audit_logs_project_created", "project_id", "created_at"),
        Index("ix_audit_logs_resource", "resource_type", "resource_id"),
    )


class Certificate(UUIDPrimaryKeyMixin, Base):
    """Committee certificates uploaded by Project Leader (ROLE.md & README.md §7.2)."""

    __tablename__ = "certificates"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    recipient_user_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    title: Mapped[str] = mapped_column(String(200), nullable=False)
    file_object_id: Mapped[uuid.UUID | None] = mapped_column(
        UUIDBinary, ForeignKey("file_objects.id", ondelete="SET NULL"), nullable=True
    )
    status: Mapped[str] = mapped_column(String(24), default="issued", nullable=False)
    uploaded_by: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, nullable=False
    )

    __table_args__ = (
        Index("ix_certificates_project_recipient", "project_id", "recipient_user_id"),
    )


class ProjectExport(UUIDPrimaryKeyMixin, Base):
    """Permission-filtered project archive/export record (README.md §7.3 & FR-15)."""

    __tablename__ = "project_exports"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    requested_by: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    export_format: Mapped[str] = mapped_column(String(24), default="json", nullable=False)
    included_scopes_json: Mapped[list[str]] = mapped_column(JSON, default=list, nullable=False)
    status: Mapped[str] = mapped_column(String(24), default="ready", nullable=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, nullable=False
    )
