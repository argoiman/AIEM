import uuid
from datetime import datetime

from pydantic import BaseModel, Field

from app.core.permissions import FunctionTag, ModuleKey, ProjectRole


class CustomDivisionInput(BaseModel):
    name: str = Field(min_length=2, max_length=120)
    function_tags: list[FunctionTag] = Field(default_factory=lambda: [FunctionTag.LAINNYA])
    modules: list[ModuleKey] = Field(
        default_factory=lambda: [ModuleKey.TASK_CHECKLIST, ModuleKey.COMMUNICATION]
    )


class CreateProjectRequest(BaseModel):
    name: str = Field(min_length=3, max_length=200)
    description: str | None = None
    event_date: datetime | None = None
    location_text: str | None = Field(default=None, max_length=255)
    location_lat: float | None = Field(default=None, ge=-90, le=90)
    location_lng: float | None = Field(default=None, ge=-180, le=180)
    template_key: str = Field(default="custom", max_length=64)
    custom_divisions: list[CustomDivisionInput] = Field(default_factory=list)


class UpdateProjectRequest(BaseModel):
    name: str | None = Field(default=None, min_length=3, max_length=200)
    description: str | None = None
    event_date: datetime | None = None
    location_text: str | None = Field(default=None, max_length=255)
    location_lat: float | None = Field(default=None, ge=-90, le=90)
    location_lng: float | None = Field(default=None, ge=-180, le=180)
    expected_version: int | None = None


class UpdateMemberRequest(BaseModel):
    role: ProjectRole | None = None
    division_id: uuid.UUID | None = None


class MoveMemberDivisionRequest(BaseModel):
    target_division_id: uuid.UUID | None


class ProjectOut(BaseModel):
    id: uuid.UUID
    name: str
    description: str | None
    event_date: datetime | None
    location_text: str | None
    template_key: str
    status: str
    version: int
    archived_at: datetime | None
    created_at: datetime
    updated_at: datetime

    model_config = {"from_attributes": True}


class ProjectSwitcherItemOut(BaseModel):
    project: ProjectOut
    my_role: ProjectRole
    my_division_id: uuid.UUID | None


class ProjectMemberOut(BaseModel):
    id: uuid.UUID
    project_id: uuid.UUID
    user_id: uuid.UUID
    user_email: str
    user_full_name: str
    role: ProjectRole
    division_id: uuid.UUID | None
    status: str
    joined_at: datetime
