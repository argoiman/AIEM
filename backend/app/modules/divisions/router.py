import uuid

from fastapi import APIRouter, Depends, Query, Response, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext, get_project_context, require_permission
from app.core.permissions import ModuleKey, Permission
from app.core.schemas import ok
from app.db.session import get_db
from app.modules.divisions import service
from app.modules.divisions.schemas import (
    CreateDivisionRequest,
    DivisionStructureLogOut,
    MergeDivisionRequest,
    SetModuleRequest,
    SplitDivisionRequest,
    UpdateDivisionRequest,
)

router = APIRouter(prefix="/projects/{project_id}/divisions", tags=["Divisions"])


@router.get("")
async def list_divisions(
    include_archived: bool = Query(default=False),
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    items = await service.list_divisions(
        db,
        project_id=ctx.project.id,
        include_archived=include_archived,
    )
    return ok([item.model_dump(mode="json") for item in items])


@router.get("/structure-logs")
async def list_structure_logs(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    logs = await service.list_structure_logs(db, project_id=ctx.project.id)
    return ok(
        [DivisionStructureLogOut.model_validate(row).model_dump(mode="json") for row in logs]
    )


@router.post("", status_code=status.HTTP_201_CREATED)
async def create_division(
    body: CreateDivisionRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.DIVISION_MANAGE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    div = await service.create_division(
        db,
        project_id=ctx.project.id,
        actor_user_id=ctx.user.id,
        payload=body,
    )
    return ok(div.model_dump(mode="json"))


@router.patch("/{division_id}")
async def update_division(
    division_id: uuid.UUID,
    body: UpdateDivisionRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.DIVISION_MANAGE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    div = await service.update_division(
        db,
        project_id=ctx.project.id,
        division_id=division_id,
        actor_user_id=ctx.user.id,
        payload=body,
    )
    return ok(div.model_dump(mode="json"))


@router.delete("/{division_id}", status_code=status.HTTP_204_NO_CONTENT)
async def archive_division(
    division_id: uuid.UUID,
    ctx: ProjectContext = Depends(require_permission(Permission.DIVISION_MANAGE)),
    db: AsyncSession = Depends(get_db),
) -> Response:
    await service.archive_division(
        db,
        project_id=ctx.project.id,
        division_id=division_id,
        actor_user_id=ctx.user.id,
    )
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.post("/{division_id}/merge")
async def merge_division(
    division_id: uuid.UUID,
    body: MergeDivisionRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.DIVISION_MANAGE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    target = await service.merge_division(
        db,
        project_id=ctx.project.id,
        source_division_id=division_id,
        actor_user_id=ctx.user.id,
        payload=body,
    )
    return ok(target.model_dump(mode="json"))


@router.post("/{division_id}/split", status_code=status.HTTP_201_CREATED)
async def split_division(
    division_id: uuid.UUID,
    body: SplitDivisionRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.DIVISION_MANAGE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    created = await service.split_division(
        db,
        project_id=ctx.project.id,
        source_division_id=division_id,
        actor_user_id=ctx.user.id,
        payload=body,
    )
    return ok(created.model_dump(mode="json"))


@router.put("/{division_id}/modules/{module_key}")
async def set_division_module(
    division_id: uuid.UUID,
    module_key: ModuleKey,
    body: SetModuleRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.DIVISION_MANAGE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    div = await service.set_division_module(
        db,
        project_id=ctx.project.id,
        division_id=division_id,
        module_key=module_key,
        is_enabled=body.is_enabled,
        actor_user_id=ctx.user.id,
    )
    return ok(div.model_dump(mode="json"))
