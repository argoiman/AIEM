import uuid
from decimal import Decimal

from fastapi import APIRouter, Depends, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext, get_project_context
from app.core.errors import AppError, ErrorCode
from app.core.permissions import ModuleKey, ProjectRole
from app.core.schemas import ok
from app.db.session import get_db
from app.modules.finance.models import Budget, BudgetItem
from app.modules.medical.models import MedicalStockMovement, MedicalSupply

router = APIRouter(prefix="/projects/{project_id}/medical", tags=["Medical (P3K Non-Klinis)"])

NON_CLINICAL_DISCLAIMER = (
    "Modul Medis AIEM hanya untuk perencanaan stok P3K dasar dan panduan pertolongan pertama "
    "non-klinis. Bukan alat diagnosis/resep dan tidak menggantikan tenaga kesehatan."
)


def _can_manage_medical(ctx: ProjectContext) -> bool:
    return ctx.role == ProjectRole.PROJECT_LEADER or ModuleKey.MEDICAL_P3K in ctx.enabled_modules


class CreateMedicalSupplyRequest(BaseModel):
    name: str = Field(min_length=2, max_length=200)
    unit: str = Field(default="pcs", max_length=32)
    initial_stock: int = Field(default=0, ge=0)
    estimated_unit_cost: Decimal = Field(default=Decimal("0.00"), ge=0)
    notes: str | None = None


class RecordStockMovementRequest(BaseModel):
    supply_id: uuid.UUID
    movement_type: str = Field(pattern="^(in|used)$")
    quantity: int = Field(ge=1)
    notes: str | None = None


@router.get("/supplies")
async def list_supplies(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    rows = (
        await db.scalars(
            select(MedicalSupply)
            .where(MedicalSupply.project_id == ctx.project.id)
            .order_by(MedicalSupply.name.asc())
        )
    ).all()
    return ok(
        {
            "disclaimer": NON_CLINICAL_DISCLAIMER,
            "items": [
                {
                    "id": str(s.id),
                    "name": s.name,
                    "unit": s.unit,
                    "initial_stock": s.initial_stock,
                    "current_stock": s.current_stock,
                    "estimated_unit_cost": f"{s.estimated_unit_cost:.2f}",
                }
                for s in rows
            ],
        }
    )


@router.post("/supplies", status_code=status.HTTP_201_CREATED)
async def create_supply(
    body: CreateMedicalSupplyRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    if not _can_manage_medical(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Hanya Divisi Medis atau Ketua yang dapat mengelola stok P3K.",
            status_code=403,
        )
    unit_cost = body.estimated_unit_cost.quantize(Decimal("0.01"))
    supply = MedicalSupply(
        project_id=ctx.project.id,
        name=body.name.strip(),
        unit=body.unit.strip(),
        initial_stock=body.initial_stock,
        current_stock=body.initial_stock,
        estimated_unit_cost=unit_cost,
        notes=body.notes,
    )
    db.add(supply)
    await db.flush()

    # README §19.2: Medical P3K purchases sync directly to draft RAB (bypassing general Logistics)
    if unit_cost > 0 and body.initial_stock > 0:
        budget = await db.scalar(
            select(Budget)
            .where(Budget.project_id == ctx.project.id)
            .order_by(Budget.created_at.asc())
        )
        if budget is None:
            budget = Budget(
                project_id=ctx.project.id,
                title="RAB Utama Proyek",
                budget_cap=Decimal("0.00"),
                status="draft",
            )
            db.add(budget)
            await db.flush()
        db.add(
            BudgetItem(
                project_id=ctx.project.id,
                budget_id=budget.id,
                division_id=ctx.division_id,
                source_type="medical",
                source_id=supply.id,
                name=f"P3K: {supply.name}",
                category="medical_p3k",
                quantity=body.initial_stock,
                unit_price=unit_cost,
                estimated_total=(Decimal(body.initial_stock) * unit_cost).quantize(Decimal("0.01")),
                status="draft",
            )
        )

    await db.commit()
    await db.refresh(supply)
    return ok(
        {
            "id": str(supply.id),
            "name": supply.name,
            "current_stock": supply.current_stock,
            "disclaimer": NON_CLINICAL_DISCLAIMER,
        }
    )


@router.post("/stock-movements", status_code=status.HTTP_201_CREATED)
async def record_stock_movement(
    body: RecordStockMovementRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    if not _can_manage_medical(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Hanya Divisi Medis atau Ketua yang dapat mencatat penggunaan P3K.",
            status_code=403,
        )
    supply = await db.scalar(
        select(MedicalSupply).where(
            MedicalSupply.id == body.supply_id,
            MedicalSupply.project_id == ctx.project.id,
        )
    )
    if supply is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Perlengkapan P3K tidak ditemukan.",
            status_code=404,
        )

    if body.movement_type == "used":
        if body.quantity > supply.current_stock:
            raise AppError(
                code=ErrorCode.VALIDATION_ERROR,
                message="Stok P3K tidak mencukupi untuk jumlah penggunaan.",
                status_code=400,
            )
        supply.current_stock -= body.quantity
    else:
        supply.current_stock += body.quantity

    mv = MedicalStockMovement(
        project_id=ctx.project.id,
        supply_id=supply.id,
        movement_type=body.movement_type,
        quantity=body.quantity,
        notes=body.notes,
        recorded_by=ctx.user.id,
    )
    db.add(mv)
    await db.commit()
    return ok(
        {
            "movement_id": str(mv.id),
            "supply_id": str(supply.id),
            "current_stock": supply.current_stock,
        }
    )
