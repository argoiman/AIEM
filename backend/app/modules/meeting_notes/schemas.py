import uuid
from datetime import datetime
from enum import StrEnum

from pydantic import BaseModel, Field


class NoteType(StrEnum):
    PLENO = "pleno"
    COORDINATION = "coordination"
    DIVISION_INTERNAL = "division_internal"
    EVALUATION = "evaluation"


class NoteVisibility(StrEnum):
    ALL_COMMITTEE = "all_committee"
    COORDINATORS_ONLY = "coordinators_only"
    DIVISION_ONLY = "division_only"


class AttendanceStatus(StrEnum):
    PRESENT = "present"
    EXCUSED = "excused"
    ABSENT = "absent"


class AttendeeInput(BaseModel):
    user_id: uuid.UUID
    attendance_status: AttendanceStatus = AttendanceStatus.PRESENT


class SectionInput(BaseModel):
    division_id: uuid.UUID | None = None
    section_type: str = Field(default="division_discussion", max_length=32)
    title: str = Field(min_length=1, max_length=200)
    content: str = Field(min_length=1)
    sort_order: int = 0


class DecisionInput(BaseModel):
    decision_number: int = Field(ge=1)
    content: str = Field(min_length=1)
    division_id: uuid.UUID | None = None


class ActionItemInput(BaseModel):
    description: str = Field(min_length=2, max_length=255)
    division_id: uuid.UUID
    pic_user_id: uuid.UUID | None = None
    due_at: datetime | None = None


class UpdateActionItemRequest(BaseModel):
    description: str | None = Field(default=None, min_length=2, max_length=255)
    pic_user_id: uuid.UUID | None = None
    due_at: datetime | None = None


class CreateMeetingNoteRequest(BaseModel):
    note_type: NoteType
    title: str = Field(min_length=3, max_length=200)
    division_id: uuid.UUID | None = None
    meeting_at: datetime
    location_or_link: str | None = Field(default=None, max_length=255)
    agenda: list[str] = Field(default_factory=list)
    follow_up_notes: str | None = None
    visibility: NoteVisibility | None = None
    attendees: list[AttendeeInput] = Field(default_factory=list)
    sections: list[SectionInput] = Field(default_factory=list)
    decisions: list[DecisionInput] = Field(default_factory=list)
    action_items: list[ActionItemInput] = Field(default_factory=list)


class UpdateMeetingNoteRequest(BaseModel):
    title: str | None = Field(default=None, min_length=3, max_length=200)
    location_or_link: str | None = None
    agenda: list[str] | None = None
    follow_up_notes: str | None = None


class PublishMeetingNoteRequest(BaseModel):
    auto_convert_action_items: bool = True


class ActionItemOut(BaseModel):
    id: uuid.UUID
    description: str
    division_id: uuid.UUID
    pic_user_id: uuid.UUID | None
    due_at: datetime | None
    task_id: uuid.UUID | None
    has_drift: bool

    model_config = {"from_attributes": True}


class MeetingNoteOut(BaseModel):
    id: uuid.UUID
    project_id: uuid.UUID
    division_id: uuid.UUID | None
    note_type: str
    title: str
    meeting_at: datetime
    location_or_link: str | None
    agenda: list[str]
    follow_up_notes: str | None
    visibility: str
    status: str
    version: int
    author_user_id: uuid.UUID
    published_at: datetime | None
    attendees: list[dict[str, object]]
    sections: list[dict[str, object]]
    decisions: list[dict[str, object]]
    action_items: list[ActionItemOut]
    created_at: datetime
    updated_at: datetime
