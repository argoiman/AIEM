import uuid
from datetime import datetime

from pydantic import BaseModel, Field


class CreateDocumentRequestPayload(BaseModel):
    letter_type: str = Field(min_length=2, max_length=64)
    title: str = Field(min_length=3, max_length=200)
    notes: str | None = None


class UpdateDocumentRequestPayload(BaseModel):
    title: str | None = Field(default=None, min_length=3, max_length=200)
    notes: str | None = None
    draft_file_ref: str | None = Field(default=None, max_length=255)


class RejectDocumentRequestPayload(BaseModel):
    revision_notes: str = Field(min_length=2, max_length=1000)


class DocumentRequestOut(BaseModel):
    id: uuid.UUID
    project_id: uuid.UUID
    requester_user_id: uuid.UUID
    requester_division_id: uuid.UUID | None
    letter_type: str
    title: str
    notes: str | None
    status: str
    draft_file_ref: str | None
    approved_by: uuid.UUID | None
    approved_at: datetime | None
    internal_stamp_code: str | None
    revision_notes: str | None
    version: int
    created_at: datetime

    model_config = {"from_attributes": True}


class ProjectDocumentOut(BaseModel):
    id: uuid.UUID
    project_id: uuid.UUID
    division_id: uuid.UUID | None
    category: str
    title: str
    visibility: str
    file_key: str
    uploaded_by: uuid.UUID
    current_version: int
    internal_stamp_code: str | None
    created_at: datetime

    model_config = {"from_attributes": True}
