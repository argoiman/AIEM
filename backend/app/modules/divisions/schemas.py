import uuid
from datetime import datetime
from typing import Any

from pydantic import BaseModel, Field

from app.core.permissions import FunctionTag, ModuleKey


class CreateDivisionRequest(BaseModel):
    name: str = Field(min_length=2, max_length=120)
    function_tags: list[FunctionTag] = Field(default_factory=lambda: [FunctionTag.LAINNYA])
    modules: list[ModuleKey] = Field(
        default_factory=lambda: [ModuleKey.TASK_CHECKLIST, ModuleKey.COMMUNICATION]
    )


class UpdateDivisionRequest(BaseModel):
    name: str | None = Field(default=None, min_length=2, max_length=120)
    function_tags: list[FunctionTag] | None = None


class MergeDivisionRequest(BaseModel):
    target_division_id: uuid.UUID


class SplitDivisionRequest(BaseModel):
    new_name: str = Field(min_length=2, max_length=120)
    function_tags: list[FunctionTag] = Field(default_factory=lambda: [FunctionTag.LAINNYA])
    modules: list[ModuleKey] = Field(
        default_factory=lambda: [ModuleKey.TASK_CHECKLIST, ModuleKey.COMMUNICATION]
    )
    member_ids: list[uuid.UUID] = Field(default_factory=list)


class SetModuleRequest(BaseModel):
    is_enabled: bool


class DivisionOut(BaseModel):
    id: uuid.UUID
    project_id: uuid.UUID
    name: str
    function_tags: list[str]
    status: str
    archived_at: datetime | None
    version: int
    enabled_modules: list[str]
    created_at: datetime


class DivisionStructureLogOut(BaseModel):
    id: uuid.UUID
    project_id: uuid.UUID
    operation: str
    actor_user_id: uuid.UUID
    source_division_id: uuid.UUID | None
    target_division_id: uuid.UUID | None
    details_json: dict[str, Any]
    created_at: datetime

    model_config = {"from_attributes": True}
