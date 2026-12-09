import uuid

from fastapi import APIRouter, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext, get_project_context
from app.core.schemas import ok
from app.db.session import get_db
from app.modules.blueprint import service
from app.modules.blueprint.schemas import CreateBlueprintRequest, UpdateBlueprintRequest

router = APIRouter(prefix="/projects/{project_id}/blueprints", tags=["Blueprint 2D"])


@router.get("")
async def list_blueprints(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    items = await service.list_blueprints(db, project_id=ctx.project.id)
    return ok([i.model_dump(mode="json") for i in items])


@router.post("", status_code=status.HTTP_201_CREATED)
async def create_blueprint(
    body: CreateBlueprintRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    bp = await service.create_blueprint(db, ctx=ctx, payload=body)
    return ok(bp.model_dump(mode="json"))


@router.patch("/{blueprint_id}")
async def update_blueprint(
    blueprint_id: uuid.UUID,
    body: UpdateBlueprintRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    bp = await service.update_blueprint(db, ctx=ctx, blueprint_id=blueprint_id, payload=body)
    return ok(bp.model_dump(mode="json"))


@router.post("/{blueprint_id}/validate")
async def validate_blueprint(
    blueprint_id: uuid.UUID,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    result = await service.validate_blueprint(db, ctx=ctx, blueprint_id=blueprint_id)
    return ok(result)


@router.post("/{blueprint_id}/confirm")
async def confirm_blueprint(
    blueprint_id: uuid.UUID,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    bp = await service.confirm_blueprint(db, ctx=ctx, blueprint_id=blueprint_id)
    return ok(bp.model_dump(mode="json"))


@router.post("/{blueprint_id}/sync-logistics")
async def sync_blueprint_to_logistics(
    blueprint_id: uuid.UUID,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    summary = await service.sync_blueprint_to_logistics(db, ctx=ctx, blueprint_id=blueprint_id)
    return ok(summary)
