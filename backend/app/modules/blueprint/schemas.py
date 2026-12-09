import uuid
from datetime import datetime
from decimal import Decimal

from pydantic import BaseModel, Field


class BlueprintElementInput(BaseModel):
    source_element_id: str = Field(min_length=2, max_length=100)
    element_type: str = Field(min_length=2, max_length=64)
    label: str = Field(min_length=1, max_length=200)
    x: Decimal
    y: Decimal
    width: Decimal
    height: Decimal
    quantity: int = Field(default=1, ge=1)


class CreateBlueprintRequest(BaseModel):
    name: str = Field(min_length=2, max_length=200)
    room_width: Decimal = Field(gt=0)
    room_height: Decimal = Field(gt=0)
    unit: str = Field(default="meter", max_length=16)
    room_shape: str = Field(default="rectangle", max_length=32)
    elements: list[BlueprintElementInput] = Field(default_factory=list)


class UpdateBlueprintRequest(BaseModel):
    name: str | None = Field(default=None, min_length=2, max_length=200)
    room_width: Decimal | None = Field(default=None, gt=0)
    room_height: Decimal | None = Field(default=None, gt=0)
    elements: list[BlueprintElementInput] | None = None


class BlueprintElementOut(BaseModel):
    id: uuid.UUID
    source_element_id: str
    element_type: str
    label: str
    x: str
    y: str
    width: str
    height: str
    quantity: int


class BlueprintOut(BaseModel):
    id: uuid.UUID
    project_id: uuid.UUID
    name: str
    room_width: str
    room_height: str
    unit: str
    room_shape: str
    status: str
    version: int
    confirmed_by: uuid.UUID | None
    confirmed_at: datetime | None
    elements: list[BlueprintElementOut]
    created_at: datetime
