import uuid
from decimal import Decimal

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext
from app.core.errors import AppError, ErrorCode
from app.core.permissions import ModuleKey, ProjectRole
from app.modules.audit.service import record_audit
from app.modules.finance.models import Budget, BudgetItem
from app.modules.logistics.models import LogisticsCheckout, LogisticsItem
from app.modules.logistics.schemas import (
    CheckoutActionRequest,
    CostCategory,
    CreateLogisticsItemRequest,
    LogisticsItemOut,
    UpdateLogisticsItemRequest,
)


def _can_manage_logistics(ctx: ProjectContext) -> bool:
    return (
        ctx.role == ProjectRole.PROJECT_LEADER
        or ModuleKey.LOGISTICS_INVENTORY in ctx.enabled_modules
    )


def _to_out(item: LogisticsItem) -> LogisticsItemOut:
    return LogisticsItemOut(
        id=item.id,
        project_id=item.project_id,
        name=item.name,
        unit=item.unit,
        quantity=item.quantity,
        cost_category=item.cost_category,
        is_paid_procurement=item.cost_category in {CostCategory.BUY.value, CostCategory.RENT.value},
        borrow_source=item.borrow_source,
        estimated_unit_price=f"{item.estimated_unit_price:.2f}",
        estimated_total=f"{item.estimated_total:.2f}",
        vendor_name=item.vendor_name,
        readiness_status=item.readiness_status,
        notes=item.notes,
        source_element_id=item.source_element_id,
        sync_status=item.sync_status,
        version=item.version,
        created_at=item.created_at,
    )


async def _sync_paid_item_to_draft_rab(
    db: AsyncSession,
    *,
    item: LogisticsItem,
    division_id: uuid.UUID | None,
) -> None:
    """Auto-sync buy/rent items into draft RAB; never push available/borrow items."""
    is_paid = item.cost_category in {CostCategory.BUY.value, CostCategory.RENT.value}
    existing = await db.scalar(
        select(BudgetItem).where(
            BudgetItem.project_id == item.project_id,
            BudgetItem.source_type == "logistics",
            BudgetItem.source_id == item.id,
        )
    )
    if not is_paid:
        if existing is not None and existing.status == "draft":
            await db.delete(existing)
        return

    budget = await db.scalar(
        select(Budget)
        .where(Budget.project_id == item.project_id)
        .order_by(Budget.created_at.asc())
    )
    if budget is None:
        budget = Budget(
            project_id=item.project_id,
            title="RAB Utama Proyek",
            budget_cap=Decimal("0.00"),
            status="draft",
        )
        db.add(budget)
        await db.flush()

    if existing is None:
        db.add(
            BudgetItem(
                project_id=item.project_id,
                budget_id=budget.id,
                division_id=division_id,
                source_type="logistics",
                source_id=item.id,
                name=item.name,
                category=f"logistics_{item.cost_category}",
                quantity=item.quantity,
                unit_price=item.estimated_unit_price,
                estimated_total=item.estimated_total,
                status="draft",
            )
        )
    else:
        existing.name = item.name
        existing.category = f"logistics_{item.cost_category}"
        existing.quantity = item.quantity
        existing.unit_price = item.estimated_unit_price
        existing.estimated_total = item.estimated_total


async def list_items(
    db: AsyncSession,
    *,
    project_id: uuid.UUID,
    table_type: str | None = None,
) -> list[LogisticsItemOut]:
    stmt = select(LogisticsItem).where(LogisticsItem.project_id == project_id)
    if table_type == "paid":
        stmt = stmt.where(LogisticsItem.cost_category.in_(["buy", "rent"]))
    elif table_type == "free":
        stmt = stmt.where(LogisticsItem.cost_category.in_(["available", "borrow"]))
    stmt = stmt.order_by(LogisticsItem.created_at.desc())
    rows = (await db.scalars(stmt)).all()
    return [_to_out(r) for r in rows]


async def create_item(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    payload: CreateLogisticsItemRequest,
) -> LogisticsItemOut:
    if not _can_manage_logistics(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak memiliki izin mengelola inventaris Logistik.",
            status_code=403,
        )
    unit_price = payload.estimated_unit_price.quantize(Decimal("0.01"))
    total = (Decimal(payload.quantity) * unit_price).quantize(Decimal("0.01"))

    item = LogisticsItem(
        project_id=ctx.project.id,
        division_id=ctx.division_id,
        name=payload.name.strip(),
        unit=payload.unit.strip(),
        quantity=payload.quantity,
        cost_category=payload.cost_category.value,
        borrow_source=payload.borrow_source,
        estimated_unit_price=unit_price,
        estimated_total=total,
        vendor_name=payload.vendor_name,
        readiness_status=payload.readiness_status.value,
        notes=payload.notes,
        sync_status="manual",
    )
    db.add(item)
    await db.flush()
    await _sync_paid_item_to_draft_rab(db, item=item, division_id=ctx.division_id)
    await db.commit()
    await db.refresh(item)
    return _to_out(item)


async def update_item(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    item_id: uuid.UUID,
    payload: UpdateLogisticsItemRequest,
) -> LogisticsItemOut:
    if not _can_manage_logistics(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak memiliki izin mengubah inventaris Logistik.",
            status_code=403,
        )
    item = await db.scalar(
        select(LogisticsItem).where(
            LogisticsItem.id == item_id,
            LogisticsItem.project_id == ctx.project.id,
        )
    )
    if item is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Item logistik tidak ditemukan.",
            status_code=404,
        )
    if payload.name is not None:
        item.name = payload.name.strip()
    if payload.unit is not None:
        item.unit = payload.unit.strip()
    if payload.quantity is not None:
        item.quantity = payload.quantity
    if payload.cost_category is not None:
        item.cost_category = payload.cost_category.value
    if "borrow_source" in payload.model_fields_set:
        item.borrow_source = payload.borrow_source
    if payload.estimated_unit_price is not None:
        item.estimated_unit_price = payload.estimated_unit_price.quantize(Decimal("0.01"))
    if "vendor_name" in payload.model_fields_set:
        item.vendor_name = payload.vendor_name
    if payload.readiness_status is not None:
        item.readiness_status = payload.readiness_status.value
    if "notes" in payload.model_fields_set:
        item.notes = payload.notes

    item.estimated_total = (Decimal(item.quantity) * item.estimated_unit_price).quantize(
        Decimal("0.01")
    )
    item.version += 1

    await _sync_paid_item_to_draft_rab(
        db, item=item, division_id=item.division_id or ctx.division_id
    )
    await db.commit()
    await db.refresh(item)
    return _to_out(item)


async def record_checkout_action(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    item_id: uuid.UUID,
    action_type: str,
    payload: CheckoutActionRequest,
) -> LogisticsCheckout:
    if not _can_manage_logistics(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak memiliki izin mencatat check-out/check-in barang.",
            status_code=403,
        )
    item = await db.scalar(
        select(LogisticsItem).where(
            LogisticsItem.id == item_id,
            LogisticsItem.project_id == ctx.project.id,
        )
    )
    if item is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Item logistik tidak ditemukan.",
            status_code=404,
        )
    if payload.quantity > item.quantity:
        raise AppError(
            code=ErrorCode.VALIDATION_ERROR,
            message="Jumlah check-out/check-in melebihi total kuantitas barang.",
            status_code=400,
        )
    entry = LogisticsCheckout(
        project_id=ctx.project.id,
        item_id=item.id,
        action_type=action_type,
        quantity=payload.quantity,
        pic_user_id=ctx.user.id,
        condition_notes=payload.condition_notes,
    )
    db.add(entry)
    item.readiness_status = "in_use" if action_type == "checkout" else "returned"
    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action=f"logistics.{action_type}",
        resource_type="logistics_item",
        resource_id=item.id,
        summary={"quantity": payload.quantity},
    )
    await db.commit()
    await db.refresh(entry)
    return entry
