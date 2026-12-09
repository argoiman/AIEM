import uuid
from datetime import datetime
from decimal import Decimal

from sqlalchemy import DateTime, ForeignKey, Index, Integer, Numeric, String, Text
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base, TimestampMixin, UUIDBinary, UUIDPrimaryKeyMixin, VersionMixin, utc_now


class LogisticsItem(UUIDPrimaryKeyMixin, TimestampMixin, VersionMixin, Base):
    """Logistics inventory separating Paid (buy/rent -> RAB) vs Free (available/borrow)."""

    __tablename__ = "logistics_items"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    division_id: Mapped[uuid.UUID | None] = mapped_column(
        UUIDBinary, ForeignKey("divisions.id", ondelete="SET NULL"), nullable=True
    )
    name: Mapped[str] = mapped_column(String(200), nullable=False)
    unit: Mapped[str] = mapped_column(String(32), default="unit", nullable=False)
    quantity: Mapped[int] = mapped_column(Integer, default=1, nullable=False)
    cost_category: Mapped[str] = mapped_column(String(24), default="available", nullable=False)
    borrow_source: Mapped[str | None] = mapped_column(String(64), nullable=True)
    estimated_unit_price: Mapped[Decimal] = mapped_column(
        Numeric(15, 2), default=Decimal("0.00"), nullable=False
    )
    estimated_total: Mapped[Decimal] = mapped_column(
        Numeric(15, 2), default=Decimal("0.00"), nullable=False
    )
    vendor_name: Mapped[str | None] = mapped_column(String(200), nullable=True)
    readiness_status: Mapped[str] = mapped_column(String(32), default="unchecked", nullable=False)
    notes: Mapped[str | None] = mapped_column(Text, nullable=True)
    source_blueprint_id: Mapped[uuid.UUID | None] = mapped_column(UUIDBinary, nullable=True)
    source_element_id: Mapped[str | None] = mapped_column(String(100), nullable=True)
    sync_status: Mapped[str] = mapped_column(String(24), default="manual", nullable=False)

    __table_args__ = (
        Index(
            "ix_logistics_items_project_cat_status",
            "project_id",
            "cost_category",
            "readiness_status",
        ),
        Index("ix_logistics_items_project_source", "project_id", "source_element_id"),
    )


class LogisticsCheckout(UUIDPrimaryKeyMixin, Base):
    __tablename__ = "logistics_checkouts"

    project_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("projects.id", ondelete="CASCADE"), nullable=False
    )
    item_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("logistics_items.id", ondelete="CASCADE"), nullable=False
    )
    action_type: Mapped[str] = mapped_column(String(16), nullable=False)  # checkout | checkin
    quantity: Mapped[int] = mapped_column(Integer, nullable=False)
    pic_user_id: Mapped[uuid.UUID] = mapped_column(
        UUIDBinary, ForeignKey("users.id", ondelete="RESTRICT"), nullable=False
    )
    condition_notes: Mapped[str | None] = mapped_column(Text, nullable=True)
    occurred_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, nullable=False
    )

    __table_args__ = (Index("ix_logistics_checkouts_item", "item_id", "occurred_at"),)
