import uuid

from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext, get_project_context
from app.core.schemas import ok
from app.db.session import get_db
from app.modules.logistics import service
from app.modules.logistics.schemas import (
    CheckoutActionRequest,
    CreateLogisticsItemRequest,
    UpdateLogisticsItemRequest,
)

router = APIRouter(prefix="/projects/{project_id}/logistics", tags=["Logistics"])


@router.get("/items")
async def list_items(
    table_type: str | None = Query(default=None, pattern="^(paid|free)$"),
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    items = await service.list_items(db, project_id=ctx.project.id, table_type=table_type)
    return ok([i.model_dump(mode="json") for i in items])


@router.post("/items", status_code=status.HTTP_201_CREATED)
async def create_item(
    body: CreateLogisticsItemRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    item = await service.create_item(db, ctx=ctx, payload=body)
    return ok(item.model_dump(mode="json"))


@router.patch("/items/{item_id}")
async def update_item(
    item_id: uuid.UUID,
    body: UpdateLogisticsItemRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    item = await service.update_item(db, ctx=ctx, item_id=item_id, payload=body)
    return ok(item.model_dump(mode="json"))


@router.post("/items/{item_id}/checkout", status_code=status.HTTP_201_CREATED)
async def checkout_item(
    item_id: uuid.UUID,
    body: CheckoutActionRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    entry = await service.record_checkout_action(
        db, ctx=ctx, item_id=item_id, action_type="checkout", payload=body
    )
    return ok(
        {
            "id": str(entry.id),
            "item_id": str(entry.item_id),
            "action_type": entry.action_type,
            "quantity": entry.quantity,
            "occurred_at": entry.occurred_at.isoformat(),
        }
    )


@router.post("/items/{item_id}/checkin", status_code=status.HTTP_201_CREATED)
async def checkin_item(
    item_id: uuid.UUID,
    body: CheckoutActionRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    entry = await service.record_checkout_action(
        db, ctx=ctx, item_id=item_id, action_type="checkin", payload=body
    )
    return ok(
        {
            "id": str(entry.id),
            "item_id": str(entry.item_id),
            "action_type": entry.action_type,
            "quantity": entry.quantity,
            "occurred_at": entry.occurred_at.isoformat(),
        }
    )
