import uuid

from fastapi import APIRouter, Depends, Query, Response, status
from pydantic import BaseModel
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import (
    AuthenticatedPrincipal,
    ProjectContext,
    get_current_principal,
    get_project_context,
    require_permission,
)
from app.core.permissions import Permission, ProjectRole, resolve_permissions
from app.core.schemas import ok
from app.db.session import get_db
from app.modules.audit.service import record_audit
from app.modules.projects import service
from app.modules.projects.schemas import (
    CreateProjectRequest,
    MoveMemberDivisionRequest,
    ProjectOut,
    UpdateMemberRequest,
    UpdateProjectRequest,
)
from app.modules.projects.templates import PROJECT_TEMPLATES


class SimulationModeRequest(BaseModel):
    simulated_role: ProjectRole
    simulated_division_id: uuid.UUID | None = None

templates_router = APIRouter(prefix="/project-templates", tags=["Project Templates"])
router = APIRouter(prefix="/projects", tags=["Projects"])


@templates_router.get("")
async def list_templates() -> dict[str, object]:
    items = [
        {
            "key": t.key,
            "name": t.name,
            "description": t.description,
            "divisions": [
                {
                    "name": d.name,
                    "function_tags": [tag.value for tag in d.function_tags],
                    "modules": [m.value for m in d.modules],
                }
                for d in t.divisions
            ],
        }
        for t in PROJECT_TEMPLATES.values()
    ]
    return ok(items)


@router.get("")
async def list_my_projects(
    status_filter: str | None = Query(default=None, alias="status"),
    principal: AuthenticatedPrincipal = Depends(get_current_principal),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    items = await service.list_user_projects(
        db,
        user_id=principal.user.id,
        status_filter=status_filter,
    )
    return ok([item.model_dump(mode="json") for item in items])


@router.post("", status_code=status.HTTP_201_CREATED)
async def create_project(
    body: CreateProjectRequest,
    principal: AuthenticatedPrincipal = Depends(get_current_principal),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    project = await service.create_project(
        db,
        actor_user_id=principal.user.id,
        payload=body,
    )
    return ok(ProjectOut.model_validate(project).model_dump(mode="json"))


@router.get("/{project_id}")
async def get_project(
    ctx: ProjectContext = Depends(get_project_context),
) -> dict[str, object]:
    return ok(ProjectOut.model_validate(ctx.project).model_dump(mode="json"))


@router.patch("/{project_id}")
async def update_project(
    body: UpdateProjectRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.PROJECT_MANAGE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    updated = await service.update_project(
        db,
        project=ctx.project,
        actor_user_id=ctx.user.id,
        payload=body,
    )
    return ok(ProjectOut.model_validate(updated).model_dump(mode="json"))


@router.post("/{project_id}/archive")
async def archive_project(
    ctx: ProjectContext = Depends(require_permission(Permission.PROJECT_MANAGE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    archived = await service.archive_project(
        db,
        project=ctx.project,
        actor_user_id=ctx.user.id,
    )
    return ok(ProjectOut.model_validate(archived).model_dump(mode="json"))


@router.post("/{project_id}/restore")
async def restore_project(
    ctx: ProjectContext = Depends(require_permission(Permission.PROJECT_MANAGE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    restored = await service.restore_project(
        db,
        project=ctx.project,
        actor_user_id=ctx.user.id,
    )
    return ok(ProjectOut.model_validate(restored).model_dump(mode="json"))


@router.get("/{project_id}/my-context")
async def get_my_context(
    ctx: ProjectContext = Depends(get_project_context),
) -> dict[str, object]:
    return ok(
        {
            "project_id": str(ctx.project.id),
            "project_status": ctx.project.status,
            "role": ctx.role.value,
            "division_id": str(ctx.division_id) if ctx.division_id else None,
            "enabled_modules": sorted(m.value for m in ctx.enabled_modules),
            "permissions": sorted(p.value for p in ctx.permissions),
        }
    )


@router.post("/{project_id}/simulation-mode")
async def activate_simulation_mode(
    body: SimulationModeRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.SIMULATION_USE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    """Role Simulation Mode for Leader demo/testing; audit log ALWAYS records real user."""
    sim_perms = resolve_permissions(body.simulated_role, ctx.enabled_modules)
    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        simulated_role=body.simulated_role.value,
        action="project.simulation_mode",
        resource_type="project",
        resource_id=ctx.project.id,
        summary={"simulated_role": body.simulated_role.value},
    )
    await db.commit()
    return ok(
        {
            "is_simulation": True,
            "real_actor_user_id": str(ctx.user.id),
            "simulated_role": body.simulated_role.value,
            "simulated_division_id": (
                str(body.simulated_division_id) if body.simulated_division_id else None
            ),
            "simulated_permissions": sorted(p.value for p in sim_perms),
        }
    )


@router.get("/{project_id}/members")
async def list_members(
    ctx: ProjectContext = Depends(require_permission(Permission.MEMBER_READ)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    members = await service.list_project_members(db, project_id=ctx.project.id)
    return ok([m.model_dump(mode="json") for m in members])


@router.patch("/{project_id}/members/{member_id}")
async def update_member(
    member_id: uuid.UUID,
    body: UpdateMemberRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.MEMBER_MANAGE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    member = await service.update_project_member(
        db,
        project_id=ctx.project.id,
        member_id=member_id,
        actor_user_id=ctx.user.id,
        payload=body,
    )
    return ok(
        {
            "id": str(member.id),
            "role": member.role,
            "division_id": str(member.division_id) if member.division_id else None,
            "status": member.status,
        }
    )


@router.delete("/{project_id}/members/{member_id}", status_code=status.HTTP_204_NO_CONTENT)
async def remove_member(
    member_id: uuid.UUID,
    ctx: ProjectContext = Depends(require_permission(Permission.MEMBER_MANAGE)),
    db: AsyncSession = Depends(get_db),
) -> Response:
    await service.remove_project_member(
        db,
        project_id=ctx.project.id,
        member_id=member_id,
        actor_user_id=ctx.user.id,
    )
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.post("/{project_id}/members/{member_id}/move-division")
async def move_member_division(
    member_id: uuid.UUID,
    body: MoveMemberDivisionRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.DIVISION_MANAGE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    member = await service.move_member_division(
        db,
        project_id=ctx.project.id,
        member_id=member_id,
        target_division_id=body.target_division_id,
        actor_user_id=ctx.user.id,
    )
    return ok(
        {
            "id": str(member.id),
            "division_id": str(member.division_id) if member.division_id else None,
        }
    )
