import uuid
from datetime import datetime
from enum import StrEnum

from pydantic import BaseModel, Field


class SessionCategory(StrEnum):
    OPENING = "opening"
    MATERIAL = "material"
    ISHOMA = "ishoma"
    ENTERTAINMENT = "entertainment"
    CLOSING = "closing"
    OTHER = "other"


class CreateRundownSessionRequest(BaseModel):
    title: str = Field(min_length=2, max_length=200)
    category: SessionCategory = SessionCategory.OTHER
    sort_order: int = 0
    planned_start_at: datetime
    planned_duration_minutes: int = Field(ge=1, le=1440)
    public_notes: str | None = None
    core_committee_notes: str | None = None
    leader_attendance_required: bool = False


class UpdateRundownSessionRequest(BaseModel):
    title: str | None = Field(default=None, min_length=2, max_length=200)
    category: SessionCategory | None = None
    sort_order: int | None = None
    planned_start_at: datetime | None = None
    planned_duration_minutes: int | None = Field(default=None, ge=1, le=1440)
    public_notes: str | None = None
    core_committee_notes: str | None = None
    leader_attendance_required: bool | None = None
    reason: str | None = Field(default=None, max_length=255)
    expected_version: int | None = None


class ShiftScheduleRequest(BaseModel):
    shift_minutes: int = Field(ge=-480, le=480)
    apply_to_subsequent: bool = True
    reason: str = Field(min_length=2, max_length=255)


class UpsertReadinessRequest(BaseModel):
    division_id: uuid.UUID
    is_ready: bool
    notes: str | None = None


class AddResponsibilityRequest(BaseModel):
    division_id: uuid.UUID
    pic_user_id: uuid.UUID | None = None
    requirement_label: str = Field(min_length=2, max_length=120)


class RundownSessionOut(BaseModel):
    id: uuid.UUID
    project_id: uuid.UUID
    title: str
    category: str
    sort_order: int
    planned_start_at: datetime
    planned_end_at: datetime
    planned_duration_sec: int
    public_notes: str | None
    core_committee_notes: str | None
    leader_attendance_required: bool
    actual_start_at: datetime | None
    actual_end_at: datetime | None
    delta_sec: int | None
    status: str
    version: int
    readiness: list[dict[str, object]]
    responsibilities: list[dict[str, object]]


class ScheduleChangeLogOut(BaseModel):
    id: uuid.UUID
    session_id: uuid.UUID
    old_start_at: datetime
    new_start_at: datetime
    old_end_at: datetime
    new_end_at: datetime
    shift_sec: int
    reason: str
    changed_by: uuid.UUID
    created_at: datetime

    model_config = {"from_attributes": True}
