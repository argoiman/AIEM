import uuid
from datetime import datetime

from pydantic import BaseModel, Field

from app.core.permissions import ProjectRole


class CreateInvitationRequest(BaseModel):
    target_role: ProjectRole
    division_id: uuid.UUID | None = None
    expires_in_hours: int = Field(default=72, ge=1, le=336)


class AcceptInvitationRequest(BaseModel):
    token: str = Field(min_length=16, max_length=256)


class InvitationOut(BaseModel):
    id: uuid.UUID
    project_id: uuid.UUID
    division_id: uuid.UUID | None
    target_role: ProjectRole
    expires_at: datetime
    used_at: datetime | None
    revoked_at: datetime | None
    created_at: datetime

    model_config = {"from_attributes": True}


class InvitationCreatedOut(InvitationOut):
    """Raw opaque token is returned ONCE upon creation and never stored in plaintext."""

    token: str

class InvitationPreviewOut(BaseModel):
    project_id: uuid.UUID
    project_name: str
    division_id: uuid.UUID | None
    division_name: str | None
    target_role: ProjectRole
    expires_at: datetime