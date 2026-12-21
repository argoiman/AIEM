import uuid
from datetime import datetime
from decimal import Decimal
from enum import StrEnum

from pydantic import BaseModel, Field


class CostCategory(StrEnum):
    BUY = "buy"
    RENT = "rent"
    AVAILABLE = "available"
    BORROW = "borrow"


class ReadinessStatus(StrEnum):
    UNCHECKED = "unchecked"
    PREPARING = "preparing"
    READY = "ready"
    IN_USE = "in_use"
    RETURNED = "returned"
    DAMAGED_OR_LOST = "damaged_or_lost"


class CreateLogisticsItemRequest(BaseModel):
    name: str = Field(min_length=2, max_length=200)
    unit: str = Field(default="unit", max_length=32)
    quantity: int = Field(default=1, ge=1)
    cost_category: CostCategory = CostCategory.AVAILABLE
    borrow_source: str | None = Field(default=None, max_length=64)
    estimated_unit_price: Decimal = Field(default=Decimal("0.00"), ge=0)
    vendor_name: str | None = Field(default=None, max_length=200)
    readiness_status: ReadinessStatus = ReadinessStatus.UNCHECKED
    notes: str | None = None


class UpdateLogisticsItemRequest(BaseModel):
    name: str | None = Field(default=None, min_length=2, max_length=200)
    unit: str | None = Field(default=None, max_length=32)
    quantity: int | None = Field(default=None, ge=1)
    cost_category: CostCategory | None = None
    borrow_source: str | None = None
    estimated_unit_price: Decimal | None = Field(default=None, ge=0)
    vendor_name: str | None = None
    readiness_status: ReadinessStatus | None = None
    notes: str | None = None


class CheckoutActionRequest(BaseModel):
    quantity: int = Field(ge=1)
    condition_notes: str | None = None


class LogisticsItemOut(BaseModel):
    id: uuid.UUID
    project_id: uuid.UUID
    name: str
    unit: str
    quantity: int
    cost_category: str
    is_paid_procurement: bool
    borrow_source: str | None
    estimated_unit_price: str
    estimated_total: str
    vendor_name: str | None
    readiness_status: str
    notes: str | None
    source_element_id: str | None
    sync_status: str
    version: int
    created_at: datetime
