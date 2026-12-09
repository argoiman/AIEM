import uuid
from datetime import datetime
from typing import Any

from sqlalchemy import (
    JSON,
    Boolean,
    DateTime,
    ForeignKey,
    Index,
    Integer,
    String,
    Text,
    UniqueConstraint,
)
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base, TimestampMixin, UUIDBinary, UUIDPrimaryKeyMixin, utc_now


class AIJob(UUIDPrimaryKeyMixin, TimestampMixin, Base):
    """Persisted AI operation draft & human-in-the-loop review state (AI-ARCHITECTURE.md §12)."""

    __tablename__ = "ai_jobs"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    operation_key: Mapped[str] = mapped_column(String(64), nullable=False)
    requester_user_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    source_resource_type: Mapped[str | None] = mapped_column(String(64), nullable=True)
    source_resource_id: Mapped[uuid.UUID | None] = mapped_column(UUIDBinary, nullable=True)
    provider_used: Mapped[str | None] = mapped_column(String(32), nullable=True)
    model_used: Mapped[str | None] = mapped_column(String(100), nullable=True)
    fallback_used: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    status: Mapped[str] = mapped_column(String(24), default="queued", nullable=False)
    context_meta_json: Mapped[dict[str, Any]] = mapped_column(JSON, default=dict, nullable=False)
    output_json: Mapped[dict[str, Any] | None] = mapped_column(JSON, nullable=True)
    error_code: Mapped[str | None] = mapped_column(String(64), nullable=True)
    latency_ms: Mapped[int | None] = mapped_column(Integer, nullable=True)
    reviewer_user_id: Mapped[uuid.UUID | None] = mapped_column(
        UUIDBinary, ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    reviewed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    reviewer_notes: Mapped[str | None] = mapped_column(Text, nullable=True)

    __table_args__ = (
        Index("ix_ai_jobs_project_op_status", "project_id", "operation_key", "status"),
    )


class AIUsageQuota(UUIDPrimaryKeyMixin, Base):
    """Per-user / per-project daily AI quota counter (README.md §24.4)."""

    __tablename__ = "ai_usage_quotas"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    user_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    operation_key: Mapped[str] = mapped_column(String(64), nullable=False)
    usage_date: Mapped[str] = mapped_column(String(10), nullable=False)  # YYYY-MM-DD UTC
    usage_count: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, onupdate=utc_now, nullable=False
    )

    __table_args__ = (
        UniqueConstraint(
            "project_id",
            "user_id",
            "operation_key",
            "usage_date",
            name="uq_ai_quota_proj_user_op_date",
        ),
    )
