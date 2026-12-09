import uuid
from datetime import UTC, datetime
from decimal import Decimal

from sqlalchemy import delete, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext
from app.core.errors import AppError, ErrorCode
from app.core.permissions import ModuleKey, ProjectRole
from app.modules.audit.service import record_audit
from app.modules.blueprint.models import BlueprintElement, BlueprintLayout
from app.modules.blueprint.schemas import (
    BlueprintElementInput,
    BlueprintElementOut,
    BlueprintOut,
    CreateBlueprintRequest,
    UpdateBlueprintRequest,
)
from app.modules.logistics.models import LogisticsItem


def _can_edit_blueprint(ctx: ProjectContext) -> bool:
    return ctx.role == ProjectRole.PROJECT_LEADER or ModuleKey.BLUEPRINT_2D in ctx.enabled_modules


def validate_blueprint_geometry(
    *,
    room_width: Decimal,
    room_height: Decimal,
    elements: list[BlueprintElementInput] | list[BlueprintElement],
) -> list[str]:
    """Deterministic backend geometry validator (README §15.4 & REQUIREMENT.md FR-08)."""
    errors: list[str] = []
    if room_width <= 0 or room_height <= 0:
        errors.append("Dimensi ruangan harus bernilai positif.")

    seen_ids: set[str] = set()
    for elem in elements:
        sid = elem.source_element_id.strip()
        if not sid:
            errors.append("Elemen wajib memiliki source_element_id.")
        elif sid in seen_ids:
            errors.append(f"Duplikasi source_element_id: {sid}")
        seen_ids.add(sid)

        if elem.quantity < 1:
            errors.append(f"Quantity elemen {sid} tidak boleh kurang dari 1.")
        if elem.width <= 0 or elem.height <= 0:
            errors.append(f"Ukuran lebar/tinggi elemen {sid} harus > 0.")
        if elem.x < 0 or elem.y < 0:
            errors.append(f"Koordinat (x, y) elemen {sid} tidak boleh negatif.")
        if elem.x + elem.width > room_width or elem.y + elem.height > room_height:
            errors.append(
                f"Elemen {sid} ({elem.label}) melewati batas dimensi ruangan "
                f"({room_width}x{room_height})."
            )
    return errors


async def _hydrate(db: AsyncSession, bp: BlueprintLayout) -> BlueprintOut:
    elems = (
        await db.scalars(
            select(BlueprintElement)
            .where(BlueprintElement.blueprint_id == bp.id)
            .order_by(BlueprintElement.source_element_id.asc())
        )
    ).all()
    return BlueprintOut(
        id=bp.id,
        project_id=bp.project_id,
        name=bp.name,
        room_width=f"{bp.room_width:.2f}",
        room_height=f"{bp.room_height:.2f}",
        unit=bp.unit,
        room_shape=bp.room_shape,
        status=bp.status,
        version=bp.version,
        confirmed_by=bp.confirmed_by,
        confirmed_at=bp.confirmed_at,
        elements=[
            BlueprintElementOut(
                id=e.id,
                source_element_id=e.source_element_id,
                element_type=e.element_type,
                label=e.label,
                x=f"{e.x:.2f}",
                y=f"{e.y:.2f}",
                width=f"{e.width:.2f}",
                height=f"{e.height:.2f}",
                quantity=e.quantity,
            )
            for e in elems
        ],
        created_at=bp.created_at,
    )


async def list_blueprints(db: AsyncSession, *, project_id: uuid.UUID) -> list[BlueprintOut]:
    rows = (
        await db.scalars(
            select(BlueprintLayout)
            .where(BlueprintLayout.project_id == project_id)
            .order_by(BlueprintLayout.created_at.desc())
        )
    ).all()
    return [await _hydrate(db, bp) for bp in rows]


async def create_blueprint(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    payload: CreateBlueprintRequest,
) -> BlueprintOut:
    if not _can_edit_blueprint(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak memiliki izin membuat blueprint.",
            status_code=403,
        )
    bp = BlueprintLayout(
        project_id=ctx.project.id,
        name=payload.name.strip(),
        room_width=payload.room_width,
        room_height=payload.room_height,
        unit=payload.unit,
        room_shape=payload.room_shape,
        geometry_json={
            "room": {
                "width": float(payload.room_width),
                "height": float(payload.room_height),
                "unit": payload.unit,
            }
        },
        status="draft",
        created_by=ctx.user.id,
    )
    db.add(bp)
    await db.flush()

    for elem in payload.elements:
        db.add(
            BlueprintElement(
                project_id=ctx.project.id,
                blueprint_id=bp.id,
                source_element_id=elem.source_element_id.strip(),
                element_type=elem.element_type.strip(),
                label=elem.label.strip(),
                x=elem.x,
                y=elem.y,
                width=elem.width,
                height=elem.height,
                quantity=elem.quantity,
            )
        )

    await db.commit()
    await db.refresh(bp)
    return await _hydrate(db, bp)


async def update_blueprint(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    blueprint_id: uuid.UUID,
    payload: UpdateBlueprintRequest,
) -> BlueprintOut:
    if not _can_edit_blueprint(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak memiliki izin mengubah blueprint.",
            status_code=403,
        )
    bp = await db.scalar(
        select(BlueprintLayout).where(
            BlueprintLayout.id == blueprint_id,
            BlueprintLayout.project_id == ctx.project.id,
        )
    )
    if bp is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Blueprint tidak ditemukan.",
            status_code=404,
        )
    if payload.name is not None:
        bp.name = payload.name.strip()
    if payload.room_width is not None:
        bp.room_width = payload.room_width
    if payload.room_height is not None:
        bp.room_height = payload.room_height
    if payload.elements is not None:
        await db.execute(delete(BlueprintElement).where(BlueprintElement.blueprint_id == bp.id))
        for elem in payload.elements:
            db.add(
                BlueprintElement(
                    project_id=ctx.project.id,
                    blueprint_id=bp.id,
                    source_element_id=elem.source_element_id.strip(),
                    element_type=elem.element_type.strip(),
                    label=elem.label.strip(),
                    x=elem.x,
                    y=elem.y,
                    width=elem.width,
                    height=elem.height,
                    quantity=elem.quantity,
                )
            )
    bp.status = "draft"
    bp.version += 1
    await db.commit()
    await db.refresh(bp)
    return await _hydrate(db, bp)


async def validate_blueprint(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    blueprint_id: uuid.UUID,
) -> dict[str, object]:
    bp = await db.scalar(
        select(BlueprintLayout).where(
            BlueprintLayout.id == blueprint_id,
            BlueprintLayout.project_id == ctx.project.id,
        )
    )
    if bp is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Blueprint tidak ditemukan.",
            status_code=404,
        )
    elems = list(
        (
            await db.scalars(
                select(BlueprintElement).where(BlueprintElement.blueprint_id == bp.id)
            )
        ).all()
    )
    errors = validate_blueprint_geometry(
        room_width=bp.room_width,
        room_height=bp.room_height,
        elements=elems,
    )
    if not errors and bp.status == "draft":
        bp.status = "validated"
        await db.commit()
    return {"valid": len(errors) == 0, "errors": errors, "status": bp.status}


async def confirm_blueprint(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    blueprint_id: uuid.UUID,
) -> BlueprintOut:
    if not _can_edit_blueprint(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Hanya Production atau Ketua yang dapat mengonfirmasi blueprint.",
            status_code=403,
        )
    bp = await db.scalar(
        select(BlueprintLayout).where(
            BlueprintLayout.id == blueprint_id,
            BlueprintLayout.project_id == ctx.project.id,
        )
    )
    if bp is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Blueprint tidak ditemukan.",
            status_code=404,
        )
    elems = list(
        (
            await db.scalars(
                select(BlueprintElement).where(BlueprintElement.blueprint_id == bp.id)
            )
        ).all()
    )
    errors = validate_blueprint_geometry(
        room_width=bp.room_width,
        room_height=bp.room_height,
        elements=elems,
    )
    if errors:
        raise AppError(
            code=ErrorCode.VALIDATION_ERROR,
            message="Blueprint gagal validasi geometri dan tidak dapat dikonfirmasi.",
            status_code=422,
            details=[{"msg": e} for e in errors],
        )

    bp.status = "confirmed"
    bp.confirmed_by = ctx.user.id
    bp.confirmed_at = datetime.now(UTC)
    bp.version += 1
    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="blueprint.confirm",
        resource_type="blueprint_layout",
        resource_id=bp.id,
    )
    await db.commit()
    await db.refresh(bp)
    return await _hydrate(db, bp)


async def sync_blueprint_to_logistics(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    blueprint_id: uuid.UUID,
) -> dict[str, object]:
    """Idempotent Smart Upsert (REQUIREMENT.md FR-08 & README.md §16.5).

    - Updates ONLY blueprint-owned fields (name, quantity).
    - STRICTLY preserves Logistics-owned fields (cost_category, borrow_source,
      estimated_unit_price, vendor_name, readiness_status, notes).
    - Missing elements are marked sync_status='needs_review', NEVER auto-deleted.
    """
    if not _can_edit_blueprint(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Hanya Production atau Ketua yang dapat menyinkronkan blueprint ke Logistik.",
            status_code=403,
        )
    bp = await db.scalar(
        select(BlueprintLayout).where(
            BlueprintLayout.id == blueprint_id,
            BlueprintLayout.project_id == ctx.project.id,
        )
    )
    if bp is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Blueprint tidak ditemukan.",
            status_code=404,
        )
    if bp.status != "confirmed":
        raise AppError(
            code=ErrorCode.INVALID_STATE_TRANSITION,
            message="Blueprint harus dikonfirmasi dulu sebelum sinkronisasi ke Logistik.",
            status_code=409,
        )

    elems = (
        await db.scalars(select(BlueprintElement).where(BlueprintElement.blueprint_id == bp.id))
    ).all()
    existing_items = (
        await db.scalars(
            select(LogisticsItem).where(
                LogisticsItem.project_id == ctx.project.id,
                LogisticsItem.source_element_id.is_not(None),
            )
        )
    ).all()
    by_source_id = {item.source_element_id: item for item in existing_items}

    created_count = 0
    updated_count = 0
    current_source_ids: set[str] = set()

    for elem in elems:
        current_source_ids.add(elem.source_element_id)
        existing = by_source_id.get(elem.source_element_id)
        if existing is None:
            db.add(
                LogisticsItem(
                    project_id=ctx.project.id,
                    name=elem.label,
                    quantity=elem.quantity,
                    cost_category="available",
                    estimated_unit_price=Decimal("0.00"),
                    estimated_total=Decimal("0.00"),
                    readiness_status="unchecked",
                    source_blueprint_id=bp.id,
                    source_element_id=elem.source_element_id,
                    sync_status="synced",
                )
            )
            created_count += 1
        else:
            # Update ONLY blueprint-owned fields; preserve Logistics-owned fields!
            existing.name = elem.label
            existing.quantity = elem.quantity
            existing.estimated_total = (
                Decimal(elem.quantity) * existing.estimated_unit_price
            ).quantize(Decimal("0.01"))
            existing.source_blueprint_id = bp.id
            existing.sync_status = "synced"
            existing.version += 1
            updated_count += 1

    # Mark missing previously-synced items as needs_review (NEVER auto-delete)
    needs_review_count = 0
    for sid, item in by_source_id.items():
        if sid not in current_source_ids and item.source_blueprint_id == bp.id:
            item.sync_status = "needs_review"
            item.version += 1
            needs_review_count += 1

    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="blueprint.sync_logistics",
        resource_type="blueprint_layout",
        resource_id=bp.id,
        summary={
            "created": created_count,
            "updated": updated_count,
            "needs_review": needs_review_count,
        },
    )
    await db.commit()
    return {
        "blueprint_id": str(bp.id),
        "created": created_count,
        "updated": updated_count,
        "marked_needs_review": needs_review_count,
    }
