import uuid
from datetime import datetime
from decimal import Decimal
from enum import StrEnum

from pydantic import BaseModel, Field


class TxType(StrEnum):
    INCOME = "income"
    EXPENSE = "expense"


class CreateBudgetRequest(BaseModel):
    title: str = Field(min_length=2, max_length=200)
    budget_cap: Decimal = Field(default=Decimal("0.00"), ge=0)


class CreateBudgetItemRequest(BaseModel):
    division_id: uuid.UUID | None = None
    name: str = Field(min_length=2, max_length=200)
    category: str = Field(default="operational", max_length=64)
    quantity: int = Field(default=1, ge=1)
    unit_price: Decimal = Field(ge=0)


class CreateTransactionRequest(BaseModel):
    tx_type: TxType
    amount: Decimal = Field(gt=0)
    description: str = Field(min_length=2, max_length=255)
    budget_item_id: uuid.UUID | None = None
    receipt_file_ref: str | None = Field(default=None, max_length=255)
    occurred_at: datetime | None = None


class SubmitReimbursementRequest(BaseModel):
    title: str = Field(min_length=2, max_length=200)
    amount: Decimal = Field(gt=0)
    expense_date: datetime
    budget_item_id: uuid.UUID | None = None
    receipt_file_ref: str | None = Field(default=None, max_length=255)


class RejectReimbursementRequest(BaseModel):
    rejection_reason: str = Field(min_length=2, max_length=1000)


class CommitImportRequest(BaseModel):
    batch_id: uuid.UUID


class BudgetItemOut(BaseModel):
    id: uuid.UUID
    budget_id: uuid.UUID
    division_id: uuid.UUID | None
    source_type: str
    name: str
    category: str
    quantity: int
    unit_price: str
    estimated_total: str
    status: str


class BudgetOut(BaseModel):
    id: uuid.UUID
    project_id: uuid.UUID
    title: str
    budget_cap: str
    total_estimated: str
    cap_variance: str
    status: str
    approved_by: uuid.UUID | None
    approved_at: datetime | None
    version: int
    items: list[BudgetItemOut]


class TransactionOut(BaseModel):
    id: uuid.UUID
    project_id: uuid.UUID
    tx_type: str
    amount: str
    currency: str
    description: str
    budget_item_id: uuid.UUID | None
    reimbursement_id: uuid.UUID | None
    receipt_file_ref: str | None
    occurred_at: datetime


class ReimbursementOut(BaseModel):
    id: uuid.UUID
    project_id: uuid.UUID
    requester_user_id: uuid.UUID
    requester_division_id: uuid.UUID | None
    budget_item_id: uuid.UUID | None
    title: str
    amount: str
    expense_date: datetime
    receipt_file_ref: str | None
    requires_coordinator_approval: bool
    status: str
    coordinator_reviewed_by: uuid.UUID | None
    treasurer_verified_by: uuid.UUID | None
    rejection_reason: str | None
    created_at: datetime
