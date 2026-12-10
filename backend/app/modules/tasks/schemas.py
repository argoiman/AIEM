import uuid
from datetime import datetime
from enum import StrEnum

from pydantic import BaseModel, Field

from app.core.permissions import ModuleKey


class TaskPriority(StrEnum):
    LOW = "low"
    MEDIUM = "medium"
    HIGH = "high"
    URGENT = "urgent"


class TaskStatus(StrEnum):
    REQUESTED = "requested"
    TODO = "todo"
    IN_PROGRESS = "in_progress"
    WAITING = "waiting"
    DONE = "done"
    CANCELLED = "cancelled"


class CreateTaskRequest(BaseModel):
    division_id: uuid.UUID
    title: str = Field(min_length=2, max_length=200)
    description: str | None = None
    priority: TaskPriority = TaskPriority.MEDIUM
    due_at: datetime | None = None
    relative_deadline_days: int | None = None
    assignee_ids: list[uuid.UUID] = Field(default_factory=list)


class UpdateTaskRequest(BaseModel):
    title: str | None = Field(default=None, min_length=2, max_length=200)
    description: str | None = None
    priority: TaskPriority | None = None
    due_at: datetime | None = None
    assignee_ids: list[uuid.UUID] | None = None
    expected_version: int | None = None


class ChangeTaskStatusRequest(BaseModel):
    status: TaskStatus


class CreateChecklistItemRequest(BaseModel):
    title: str = Field(min_length=1, max_length=255)
    sort_order: int = 0


class UpdateChecklistItemRequest(BaseModel):
    title: str | None = Field(default=None, min_length=1, max_length=255)
    is_done: bool | None = None
    sort_order: int | None = None



class CreateTaskRequestPayload(BaseModel):
    from_division_id: uuid.UUID | None = None
    to_division_id: uuid.UUID
    title: str = Field(min_length=2, max_length=200)
    description: str | None = None
    priority: TaskPriority = TaskPriority.MEDIUM
    due_at: datetime | None = None


class RespondTaskRequestPayload(BaseModel):
    decision: str = Field(pattern="^(accept|reject)$")
    rejection_reason: str | None = None
    assignee_ids: list[uuid.UUID] = Field(default_factory=list)


class AddDependencyRequest(BaseModel):
    depends_on_task_id: uuid.UUID


class CreateDeliverableRequest(BaseModel):
    division_id: uuid.UUID
    module_key: ModuleKey
    title: str = Field(min_length=2, max_length=200)


class UpdateDeliverableRequest(BaseModel):
    is_fulfilled: bool


class ChecklistItemOut(BaseModel):
    id: uuid.UUID
    task_id: uuid.UUID
    title: str
    is_done: bool
    sort_order: int
    completed_at: datetime | None

    model_config = {"from_attributes": True}


class TaskOut(BaseModel):
    id: uuid.UUID
    project_id: uuid.UUID
    division_id: uuid.UUID
    title: str
    description: str | None
    priority: str
    status: str
    due_at: datetime | None
    relative_deadline_days: int | None
    source_type: str
    source_id: uuid.UUID | None
    created_by: uuid.UUID
    completed_at: datetime | None
    version: int
    assignee_ids: list[uuid.UUID]
    checklists: list[ChecklistItemOut]
    depends_on_task_ids: list[uuid.UUID]
    created_at: datetime
    updated_at: datetime


class TaskRequestOut(BaseModel):
    id: uuid.UUID
    project_id: uuid.UUID
    task_id: uuid.UUID
    from_division_id: uuid.UUID | None
    to_division_id: uuid.UUID
    requested_by: uuid.UUID
    status: str
    rejection_reason: str | None
    responded_by: uuid.UUID | None
    responded_at: datetime | None
    created_at: datetime

    model_config = {"from_attributes": True}
