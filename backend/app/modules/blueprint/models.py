import uuid
from datetime import datetime
from decimal import Decimal
from typing import Any

from sqlalchemy import (
    JSON,
    DateTime,
    ForeignKey,
    Index,
    Integer,
    Numeric,
    String,
    UniqueConstraint,
)
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base, TimestampMixin, UUIDBinary, UUIDPrimaryKeyMixin, VersionMixin


class BlueprintLayout(UUIDPrimaryKeyMixin, TimestampMixin, VersionMixin, Base):
    """Structured 2D Blueprint layout (JSON coordinates + SVG-ready)."""

    __tablename__ = "blueprint_layouts"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    name: Mapped[str] = mapped_column(String(200), nullable=False)
    room_width: Mapped[Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    room_height: Mapped[Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    unit: Mapped[str] = mapped_column(String(16), default="meter", nullable=False)
    room_shape: Mapped[str] = mapped_column(String(32), default="rectangle", nullable=False)
    geometry_json: Mapped[dict[str, Any]] = mapped_column(JSON, default=dict, nullable=False)
    status: Mapped[str] = mapped_column(String(24), default="draft", nullable=False)
    created_by: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    confirmed_by: Mapped[uuid.UUID | None] = mapped_column(
        UUIDBinary, ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )
    confirmed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)

    __table_args__ = (Index("ix_blueprints_project_status", "project_id", "status"),)


class BlueprintElement(UUIDPrimaryKeyMixin, Base):
    __tablename__ = "blueprint_elements"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    blueprint_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("blueprint_layouts.id", ondelete="CASCADE"), nullable=False
    )
    source_element_id: Mapped[str] = mapped_column(String(100), nullable=False)
    element_type: Mapped[str] = mapped_column(String(64), nullable=False)
    label: Mapped[str] = mapped_column(String(200), nullable=False)
    x: Mapped[Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    y: Mapped[Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    width: Mapped[Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    height: Mapped[Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    quantity: Mapped[int] = mapped_column(Integer, default=1, nullable=False)

    __table_args__ = (
        UniqueConstraint("blueprint_id", "source_element_id", name="uq_bp_elem_bp_source"),
    )
