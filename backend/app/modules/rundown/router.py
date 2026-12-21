import uuid

from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext, get_project_context, require_permission
from app.core.permissions import Permission
from app.core.schemas import ok
from app.db.session import get_db
from app.modules.rundown import service
from app.modules.rundown.schemas import (
    AddResponsibilityRequest,
    CreateRundownSessionRequest,
    ScheduleChangeLogOut,
    ShiftScheduleRequest,
    UpdateRundownSessionRequest,
    UpsertReadinessRequest,
)

router = APIRouter(prefix="/projects/{project_id}/rundown", tags=["Rundown & F1 Delta"])


@router.get("")
async def list_rundown(
    layer: str = Query(default="core", pattern="^(public|core)$"),
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    sessions = await service.list_rundown(db, project_id=ctx.project.id, layer=layer)
    return ok([s.model_dump(mode="json") for s in sessions])


@router.get("/live-state")
async def get_live_state(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    state = await service.get_live_state(db, project_id=ctx.project.id)
    return ok(state)


@router.get("/change-logs")
async def list_change_logs(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    logs = await service.list_change_logs(db, project_id=ctx.project.id)
    return ok([ScheduleChangeLogOut.model_validate(row).model_dump(mode="json") for row in logs])


@router.post("/sessions", status_code=status.HTTP_201_CREATED)
async def create_session(
    body: CreateRundownSessionRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    created = await service.create_session(db, ctx=ctx, payload=body)
    return ok(created.model_dump(mode="json"))


@router.patch("/sessions/{session_id}")
async def update_session(
    session_id: uuid.UUID,
    body: UpdateRundownSessionRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    updated = await service.update_session(db, ctx=ctx, session_id=session_id, payload=body)
    return ok(updated.model_dump(mode="json"))


@router.post("/sessions/{session_id}/start")
async def start_session(
    session_id: uuid.UUID,
    ctx: ProjectContext = Depends(require_permission(Permission.RUNDOWN_OPERATE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    started = await service.start_session(db, ctx=ctx, session_id=session_id)
    return ok(started.model_dump(mode="json"))


@router.post("/sessions/{session_id}/complete")
async def complete_session(
    session_id: uuid.UUID,
    ctx: ProjectContext = Depends(require_permission(Permission.RUNDOWN_OPERATE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    completed = await service.complete_session(db, ctx=ctx, session_id=session_id)
    return ok(completed.model_dump(mode="json"))


@router.post("/sessions/{session_id}/shift-schedule")
async def shift_schedule(
    session_id: uuid.UUID,
    body: ShiftScheduleRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.RUNDOWN_OPERATE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    shifted = await service.shift_schedule(db, ctx=ctx, session_id=session_id, payload=body)
    return ok([s.model_dump(mode="json") for s in shifted])


@router.put("/sessions/{session_id}/readiness")
async def upsert_readiness(
    session_id: uuid.UUID,
    body: UpsertReadinessRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    row = await service.upsert_readiness(db, ctx=ctx, session_id=session_id, payload=body)
    return ok(
        {
            "id": str(row.id),
            "session_id": str(row.session_id),
            "division_id": str(row.division_id),
            "is_ready": row.is_ready,
            "notes": row.notes,
        }
    )


@router.post("/sessions/{session_id}/responsibilities", status_code=status.HTTP_201_CREATED)
async def add_responsibility(
    session_id: uuid.UUID,
    body: AddResponsibilityRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    row = await service.add_responsibility(db, ctx=ctx, session_id=session_id, payload=body)
    return ok(
        {
            "id": str(row.id),
            "session_id": str(row.session_id),
            "division_id": str(row.division_id),
            "requirement_label": row.requirement_label,
        }
    )
