import uuid
from datetime import datetime

from fastapi import APIRouter, Depends, Query, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext, get_project_context, require_permission
from app.core.permissions import Permission
from app.core.schemas import collection, ok
from app.db.session import get_db
from app.modules.tasks import service
from app.modules.tasks.models import TaskReminder
from app.modules.tasks.schemas import (
    AddDependencyRequest,
    ChangeTaskStatusRequest,
    ChecklistItemOut,
    CreateChecklistItemRequest,
    CreateDeliverableRequest,
    CreateTaskRequest,
    CreateTaskRequestPayload,
    RespondTaskRequestPayload,
    TaskRequestOut,
    UpdateChecklistItemRequest,
    UpdateDeliverableRequest,
    UpdateTaskRequest,
)

router = APIRouter(prefix="/projects/{project_id}", tags=["Tasks & Progress"])


@router.get("/tasks")
async def list_tasks(
    division_id: uuid.UUID | None = Query(default=None),
    status_filter: str | None = Query(default=None, alias="status"),
    assignee_id: uuid.UUID | None = Query(default=None),
    page: int = Query(default=1, ge=1),
    page_size: int = Query(default=20, ge=1, le=100),
    ctx: ProjectContext = Depends(require_permission(Permission.TASK_READ)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    items, total = await service.list_tasks(
        db,
        project_id=ctx.project.id,
        division_id=division_id,
        status_filter=status_filter,
        assignee_id=assignee_id,
        page=page,
        page_size=page_size,
    )
    return collection(
        [item.model_dump(mode="json") for item in items],
        page=page,
        page_size=page_size,
        total=total,
    )


@router.post("/tasks", status_code=status.HTTP_201_CREATED)
async def create_task(
    body: CreateTaskRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.TASK_CREATE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    created = await service.create_task(db, ctx=ctx, payload=body)
    return ok(created.model_dump(mode="json"))


@router.get("/tasks/{task_id}")
async def get_task(
    task_id: uuid.UUID,
    ctx: ProjectContext = Depends(require_permission(Permission.TASK_READ)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    task = await service.get_task(db, project_id=ctx.project.id, task_id=task_id)
    return ok(task.model_dump(mode="json"))


@router.patch("/tasks/{task_id}")
async def update_task(
    task_id: uuid.UUID,
    body: UpdateTaskRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.TASK_CREATE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    updated = await service.update_task(db, ctx=ctx, task_id=task_id, payload=body)
    return ok(updated.model_dump(mode="json"))


@router.post("/tasks/{task_id}/status")
async def change_task_status(
    task_id: uuid.UUID,
    body: ChangeTaskStatusRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.TASK_READ)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    updated = await service.change_task_status(
        db, ctx=ctx, task_id=task_id, new_status=body.status
    )
    return ok(updated.model_dump(mode="json"))


@router.post("/tasks/{task_id}/checklists", status_code=status.HTTP_201_CREATED)
async def add_checklist(
    task_id: uuid.UUID,
    body: CreateChecklistItemRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.TASK_CREATE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    item = await service.add_checklist_item(db, ctx=ctx, task_id=task_id, payload=body)
    return ok(ChecklistItemOut.model_validate(item).model_dump(mode="json"))


@router.patch("/tasks/{task_id}/checklists/{item_id}")
async def update_checklist(
    task_id: uuid.UUID,
    item_id: uuid.UUID,
    body: UpdateChecklistItemRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.TASK_CREATE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    item = await service.update_checklist_item(
        db, ctx=ctx, task_id=task_id, item_id=item_id, payload=body
    )
    return ok(ChecklistItemOut.model_validate(item).model_dump(mode="json"))


@router.post("/tasks/{task_id}/dependencies", status_code=status.HTTP_201_CREATED)
async def add_dependency(
    task_id: uuid.UUID,
    body: AddDependencyRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.TASK_CREATE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    dep = await service.add_task_dependency(
        db, ctx=ctx, task_id=task_id, depends_on_task_id=body.depends_on_task_id
    )
    return ok(
        {
            "id": str(dep.id),
            "task_id": str(dep.task_id),
            "depends_on_task_id": str(dep.depends_on_task_id),
        }
    )


@router.get("/task-requests")
async def list_task_requests(
    to_division_id: uuid.UUID | None = Query(default=None),
    ctx: ProjectContext = Depends(require_permission(Permission.TASK_READ)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    reqs = await service.list_task_requests(
        db, project_id=ctx.project.id, to_division_id=to_division_id
    )
    return ok([TaskRequestOut.model_validate(r).model_dump(mode="json") for r in reqs])


@router.post("/task-requests", status_code=status.HTTP_201_CREATED)
async def create_task_request(
    body: CreateTaskRequestPayload,
    ctx: ProjectContext = Depends(require_permission(Permission.TASK_CREATE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    req = await service.create_task_request(db, ctx=ctx, payload=body)
    return ok(TaskRequestOut.model_validate(req).model_dump(mode="json"))


@router.post("/task-requests/{request_id}/respond")
async def respond_task_request(
    request_id: uuid.UUID,
    body: RespondTaskRequestPayload,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    req = await service.respond_task_request(db, ctx=ctx, request_id=request_id, payload=body)
    return ok(TaskRequestOut.model_validate(req).model_dump(mode="json"))


@router.get("/deliverables")
async def list_deliverables(
    division_id: uuid.UUID | None = Query(default=None),
    ctx: ProjectContext = Depends(require_permission(Permission.TASK_READ)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    items = await service.list_deliverables(
        db,
        project_id=ctx.project.id,
        division_id=division_id,
    )
    return ok([
        {
            "id": str(item.id),
            "division_id": str(item.division_id),
            "module_key": item.module_key,
            "title": item.title,
            "is_fulfilled": item.is_fulfilled,
            "fulfilled_at": (
                item.fulfilled_at.isoformat() if item.fulfilled_at else None
            ),
            "fulfilled_by": (
                str(item.fulfilled_by) if item.fulfilled_by else None
            ),
        }
        for item in items
    ])


@router.post("/deliverables", status_code=status.HTTP_201_CREATED)
async def create_deliverable(
    body: CreateDeliverableRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.DIVISION_MANAGE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    item = await service.create_deliverable(db, ctx=ctx, payload=body)
    return ok(
        {
            "id": str(item.id),
            "division_id": str(item.division_id),
            "module_key": item.module_key,
            "title": item.title,
            "is_fulfilled": item.is_fulfilled,
        }
    )


@router.patch("/deliverables/{deliverable_id}")
async def update_deliverable(
    deliverable_id: uuid.UUID,
    body: UpdateDeliverableRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.TASK_READ)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    item = await service.update_deliverable(
        db, ctx=ctx, deliverable_id=deliverable_id, is_fulfilled=body.is_fulfilled
    )
    return ok(
        {
            "id": str(item.id),
            "is_fulfilled": item.is_fulfilled,
            "fulfilled_at": item.fulfilled_at.isoformat() if item.fulfilled_at else None,
        }
    )


@router.delete("/deliverables/{deliverable_id}")
async def delete_deliverable(
    deliverable_id: uuid.UUID,
    ctx: ProjectContext = Depends(require_permission(Permission.DIVISION_MANAGE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    await service.delete_deliverable(
        db, ctx=ctx, deliverable_id=deliverable_id
    )
    return ok({"deleted": True, "id": str(deliverable_id)})


class CreateReminderRequest(BaseModel):
    remind_at: datetime
    target_scope: str = Field(default="pic", pattern="^(pic|division)$")
    target_user_id: uuid.UUID | None = None


@router.get("/tasks/{task_id}/reminders")
async def list_reminders(
    task_id: uuid.UUID,
    ctx: ProjectContext = Depends(require_permission(Permission.TASK_READ)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    rows = (
        await db.scalars(
            select(TaskReminder)
            .where(TaskReminder.project_id == ctx.project.id, TaskReminder.task_id == task_id)
            .order_by(TaskReminder.remind_at.asc())
        )
    ).all()
    return ok(
        [
            {
                "id": str(r.id),
                "remind_at": r.remind_at.isoformat(),
                "target_scope": r.target_scope,
                "target_user_id": str(r.target_user_id) if r.target_user_id else None,
                "is_sent": r.is_sent,
            }
            for r in rows
        ]
    )


@router.post("/tasks/{task_id}/reminders", status_code=status.HTTP_201_CREATED)
async def create_reminder(
    task_id: uuid.UUID,
    body: CreateReminderRequest,
    ctx: ProjectContext = Depends(require_permission(Permission.TASK_CREATE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    await service.get_task(db, project_id=ctx.project.id, task_id=task_id)
    rem = TaskReminder(
        project_id=ctx.project.id,
        task_id=task_id,
        remind_at=body.remind_at,
        target_scope=body.target_scope,
        target_user_id=body.target_user_id,
    )
    db.add(rem)
    await db.commit()
    await db.refresh(rem)
    return ok(
        {
            "id": str(rem.id),
            "task_id": str(rem.task_id),
            "remind_at": rem.remind_at.isoformat(),
            "target_scope": rem.target_scope,
        }
    )


@router.get("/progress")
async def get_progress(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    summary = await service.compute_project_progress(db, project_id=ctx.project.id)
    return ok(summary)
