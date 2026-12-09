import uuid
from datetime import datetime
from typing import Any

from sqlalchemy import JSON, DateTime, ForeignKey, Index, String, Text, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base, TimestampMixin, UUIDBinary, UUIDPrimaryKeyMixin, utc_now


class ProjectEvaluation(UUIDPrimaryKeyMixin, TimestampMixin, Base):
    """Index-Once deterministic evaluation snapshot upon project closing (README.md §7.4)."""

    __tablename__ = "project_evaluations"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    metrics_json: Mapped[dict[str, Any]] = mapped_column(JSON, default=dict, nullable=False)
    rule_based_findings_json: Mapped[list[str]] = mapped_column(JSON, default=list, nullable=False)
    ai_narrative: Mapped[str | None] = mapped_column(Text, nullable=True)
    review_status: Mapped[str] = mapped_column(String(24), default="draft", nullable=False)
    reviewed_by: Mapped[uuid.UUID | None] = mapped_column(
        UUIDBinary, ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    reviewed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)

    __table_args__ = (UniqueConstraint("project_id", name="uq_project_evaluations_project"),)


class ProjectLineage(UUIDPrimaryKeyMixin, Base):
    """Tracks projects created 'Dari Event Sebelumnya' without copying PII (README.md §7.5)."""

    __tablename__ = "project_lineage"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    source_project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="RESTRICT"), nullable=False
    )
    copied_components_json: Mapped[list[str]] = mapped_column(JSON, default=list, nullable=False)
    created_by: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, nullable=False
    )

    __table_args__ = (Index("ix_project_lineage_project", "project_id"),)
