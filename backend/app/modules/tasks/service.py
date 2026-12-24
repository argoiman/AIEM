import uuid
from datetime import UTC, datetime

from sqlalchemy import delete, func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext
from app.core.errors import AppError, ErrorCode
from app.core.permissions import ProjectRole
from app.modules.audit.service import record_audit
from app.modules.divisions.models import Division, DivisionModule
from app.modules.projects.models import ProjectMember
from app.modules.tasks.models import (
    DivisionDeliverable,
    Task,
    TaskAssignment,
    TaskChangeLog,
    TaskChecklistItem,
    TaskDependency,
    TaskRequest,
)
from app.modules.tasks.schemas import (
    ChecklistItemOut,
    CreateChecklistItemRequest,
    CreateDeliverableRequest,
    CreateTaskRequest,
    CreateTaskRequestPayload,
    RespondTaskRequestPayload,
    TaskOut,
    TaskStatus,
    UpdateChecklistItemRequest,
    UpdateTaskRequest,
)


async def _validate_division_in_project(
    db: AsyncSession,
    project_id: uuid.UUID,
    division_id: uuid.UUID,
) -> Division:
    div = await db.scalar(
        select(Division).where(
            Division.id == division_id,
            Division.project_id == project_id,
            Division.status == "active",
        )
    )
    if div is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Divisi tidak ditemukan dalam proyek ini.",
            status_code=404,
        )
    return div


async def _validate_users_in_project(
    db: AsyncSession,
    project_id: uuid.UUID,
    user_ids: list[uuid.UUID],
) -> None:
    if not user_ids:
        return
    unique_ids = set(user_ids)
    found = (
        await db.scalars(
            select(ProjectMember.user_id).where(
                ProjectMember.project_id == project_id,
                ProjectMember.user_id.in_(unique_ids),
                ProjectMember.status == "active",
            )
        )
    ).all()
    if len(set(found)) != len(unique_ids):
        raise AppError(
            code=ErrorCode.VALIDATION_ERROR,
            message="Salah satu PIC bukan anggota aktif proyek ini.",
            status_code=400,
        )


async def hydrate_task(db: AsyncSession, task: Task) -> TaskOut:
    assignees = list(
        (
            await db.scalars(
                select(TaskAssignment.user_id).where(TaskAssignment.task_id == task.id)
            )
        ).all()
    )
    checklists = (
        await db.scalars(
            select(TaskChecklistItem)
            .where(TaskChecklistItem.task_id == task.id)
            .order_by(TaskChecklistItem.sort_order.asc(), TaskChecklistItem.created_at.asc())
        )
    ).all()
    deps = list(
        (
            await db.scalars(
                select(TaskDependency.depends_on_task_id).where(TaskDependency.task_id == task.id)
            )
        ).all()
    )
    return TaskOut(
        id=task.id,
        project_id=task.project_id,
        division_id=task.division_id,
        title=task.title,
        description=task.description,
        priority=task.priority,
        status=task.status,
        due_at=task.due_at,
        relative_deadline_days=task.relative_deadline_days,
        source_type=task.source_type,
        source_id=task.source_id,
        created_by=task.created_by,
        completed_at=task.completed_at,
        version=task.version,
        assignee_ids=assignees,
        checklists=[ChecklistItemOut.model_validate(c) for c in checklists],
        depends_on_task_ids=deps,
        created_at=task.created_at,
        updated_at=task.updated_at,
    )


async def list_tasks(
    db: AsyncSession,
    *,
    project_id: uuid.UUID,
    division_id: uuid.UUID | None = None,
    status_filter: str | None = None,
    assignee_id: uuid.UUID | None = None,
    page: int = 1,
    page_size: int = 20,
) -> tuple[list[TaskOut], int]:
    stmt = select(Task).where(Task.project_id == project_id)
    if division_id is not None:
        stmt = stmt.where(Task.division_id == division_id)
    if status_filter is not None:
        stmt = stmt.where(Task.status == status_filter)
    if assignee_id is not None:
        stmt = stmt.join(TaskAssignment, TaskAssignment.task_id == Task.id).where(
            TaskAssignment.user_id == assignee_id
        )

    total = await db.scalar(select(func.count()).select_from(stmt.subquery())) or 0
    rows = (
        await db.scalars(
            stmt.order_by(Task.created_at.desc())
            .offset((page - 1) * page_size)
            .limit(page_size)
        )
    ).all()
    items = [await hydrate_task(db, t) for t in rows]
    return items, total


async def create_task(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    payload: CreateTaskRequest,
    source_type: str = "manual",
    source_id: uuid.UUID | None = None,
) -> TaskOut:
    await _validate_division_in_project(db, ctx.project.id, payload.division_id)
    if (
    ctx.role == ProjectRole.DIVISION_MEMBER
    and (
        ctx.division_id is None
        or payload.division_id != ctx.division_id
        )
    ):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message=(
                "Anggota divisi hanya dapat membuat tugas untuk divisinya sendiri. "
                "Gunakan permintaan tugas antar-divisi (task-requests) untuk divisi lain."
            ),
            status_code=403,
        )
    await _validate_users_in_project(db, ctx.project.id, payload.assignee_ids)

    task = Task(
        project_id=ctx.project.id,
        division_id=payload.division_id,
        title=payload.title.strip(),
        description=payload.description,
        priority=payload.priority.value,
        status=TaskStatus.TODO.value,
        due_at=payload.due_at,
        relative_deadline_days=payload.relative_deadline_days,
        source_type=source_type,
        source_id=source_id,
        created_by=ctx.user.id,
    )
    db.add(task)
    await db.flush()

    for uid in set(payload.assignee_ids):
        db.add(TaskAssignment(project_id=ctx.project.id, task_id=task.id, user_id=uid))

    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="task.create",
        resource_type="task",
        resource_id=task.id,
        summary={"title": task.title, "division_id": str(task.division_id)},
    )
    await db.commit()
    await db.refresh(task)
    return await hydrate_task(db, task)


async def get_task(
    db: AsyncSession,
    *,
    project_id: uuid.UUID,
    task_id: uuid.UUID,
) -> TaskOut:
    task = await db.scalar(
        select(Task).where(Task.id == task_id, Task.project_id == project_id)
    )
    if task is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Tugas tidak ditemukan.",
            status_code=404,
        )
    return await hydrate_task(db, task)


async def update_task(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    task_id: uuid.UUID,
    payload: UpdateTaskRequest,
) -> TaskOut:
    task = await db.scalar(
        select(Task).where(Task.id == task_id, Task.project_id == ctx.project.id)
    )
    if task is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Tugas tidak ditemukan.",
            status_code=404,
        )
    if payload.expected_version is not None and payload.expected_version != task.version:
        raise AppError(
            code=ErrorCode.VERSION_CONFLICT,
            message="Tugas telah diperbarui pengguna lain.",
            status_code=409,
        )

    if payload.title is not None:
        task.title = payload.title.strip()
    if "description" in payload.model_fields_set:
        task.description = payload.description
    if payload.priority is not None:
        task.priority = payload.priority.value
    if "due_at" in payload.model_fields_set and payload.due_at != task.due_at:
        db.add(
            TaskChangeLog(
                project_id=ctx.project.id,
                task_id=task.id,
                actor_user_id=ctx.user.id,
                field_name="due_at",
                old_value=task.due_at.isoformat() if task.due_at else None,
                new_value=payload.due_at.isoformat() if payload.due_at else None,
            )
        )
        task.due_at = payload.due_at

    if payload.assignee_ids is not None:
        await _validate_users_in_project(db, ctx.project.id, payload.assignee_ids)
        await db.execute(delete(TaskAssignment).where(TaskAssignment.task_id == task.id))
        for uid in set(payload.assignee_ids):
            db.add(TaskAssignment(project_id=ctx.project.id, task_id=task.id, user_id=uid))
        db.add(
            TaskChangeLog(
                project_id=ctx.project.id,
                task_id=task.id,
                actor_user_id=ctx.user.id,
                field_name="assignees",
                old_value=None,
                new_value=",".join(sorted(str(u) for u in set(payload.assignee_ids))),
            )
        )

    task.version += 1
    await db.commit()
    await db.refresh(task)
    return await hydrate_task(db, task)


async def change_task_status(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    task_id: uuid.UUID,
    new_status: TaskStatus,
) -> TaskOut:
    task = await db.scalar(
        select(Task).where(Task.id == task_id, Task.project_id == ctx.project.id)
    )
    if task is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Tugas tidak ditemukan.",
            status_code=404,
        )

    old_status = task.status
    task.status = new_status.value
    task.completed_at = datetime.now(UTC) if new_status == TaskStatus.DONE else None
    task.version += 1

    db.add(
        TaskChangeLog(
            project_id=ctx.project.id,
            task_id=task.id,
            actor_user_id=ctx.user.id,
            field_name="status",
            old_value=old_status,
            new_value=task.status,
        )
    )
    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="task.status.change",
        resource_type="task",
        resource_id=task.id,
        summary={"old_status": old_status, "new_status": task.status},
    )
    await db.commit()
    await db.refresh(task)
    return await hydrate_task(db, task)


async def add_checklist_item(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    task_id: uuid.UUID,
    payload: CreateChecklistItemRequest,
) -> TaskChecklistItem:
    task = await db.scalar(
        select(Task).where(Task.id == task_id, Task.project_id == ctx.project.id)
    )
    if task is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Tugas tidak ditemukan.",
            status_code=404,
        )
    item = TaskChecklistItem(
        project_id=ctx.project.id,
        task_id=task.id,
        title=payload.title.strip(),
        sort_order=payload.sort_order,
    )
    db.add(item)
    await db.commit()
    await db.refresh(item)
    return item



async def delete_deliverable(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    deliverable_id: uuid.UUID,
) -> None:
    item = await db.scalar(
        select(DivisionDeliverable).where(
            DivisionDeliverable.id == deliverable_id,
            DivisionDeliverable.project_id == ctx.project.id,
        )
    )
    if item is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Deliverable tidak ditemukan.",
            status_code=404,
        )
    if (
        ctx.role == ProjectRole.DIVISION_COORDINATOR
        and (ctx.division_id is None or item.division_id != ctx.division_id)
    ):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak dapat menghapus deliverable divisi lain.",
            status_code=403,
        )
    await db.delete(item)
    await db.commit()


async def update_checklist_item(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    task_id: uuid.UUID,
    item_id: uuid.UUID,
    payload: UpdateChecklistItemRequest,
) -> TaskChecklistItem:
    item = await db.scalar(
        select(TaskChecklistItem).where(
            TaskChecklistItem.id == item_id,
            TaskChecklistItem.task_id == task_id,
            TaskChecklistItem.project_id == ctx.project.id,
        )
    )
    if item is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Item checklist tidak ditemukan.",
            status_code=404,
        )
    if payload.title is not None:
        item.title = payload.title.strip()
    if payload.sort_order is not None:
        item.sort_order = payload.sort_order
    if payload.is_done is not None:
        item.is_done = payload.is_done
        item.completed_at = datetime.now(UTC) if payload.is_done else None
        item.completed_by = ctx.user.id if payload.is_done else None
    await db.commit()
    await db.refresh(item)
    return item


async def delete_deliverable(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    deliverable_id: uuid.UUID,
) -> None:
    item = await db.scalar(
        select(DivisionDeliverable).where(
            DivisionDeliverable.id == deliverable_id,
            DivisionDeliverable.project_id == ctx.project.id,
        )
    )
    if item is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Deliverable tidak ditemukan.",
            status_code=404,
        )
    if (
        ctx.role == ProjectRole.DIVISION_COORDINATOR
        and (ctx.division_id is None or item.division_id != ctx.division_id)
    ):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak dapat menghapus deliverable divisi lain.",
            status_code=403,
        )
    await db.delete(item)
    await db.commit()




async def create_task_request(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    payload: CreateTaskRequestPayload,
) -> TaskRequest:
    """Inter-division task request (README.md §11.1)."""

    if ctx.role in {
        ProjectRole.DIVISION_MEMBER,
        ProjectRole.DIVISION_COORDINATOR,
    }:
        if ctx.division_id is None:
            raise AppError(
                code=ErrorCode.PERMISSION_DENIED,
                message="Akun Anda belum terhubung dengan divisi.",
                status_code=403,
            )

        if (
            payload.from_division_id is not None
            and payload.from_division_id != ctx.division_id
        ):
            raise AppError(
                code=ErrorCode.PERMISSION_DENIED,
                message="Anda tidak dapat mengajukan permintaan atas nama divisi lain.",
                status_code=403,
            )

        from_division_id = ctx.division_id

    elif ctx.role == ProjectRole.PROJECT_LEADER:
        if payload.from_division_id is None:
            raise AppError(
                code=ErrorCode.VALIDATION_ERROR,
                message="Divisi asal wajib dipilih.",
                status_code=400,
            )

        from_division_id = payload.from_division_id

    else:
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Role Anda tidak dapat membuat permintaan antar divisi.",
            status_code=403,
        )

    if from_division_id == payload.to_division_id:
        raise AppError(
            code=ErrorCode.VALIDATION_ERROR,
            message="Divisi asal dan tujuan tidak boleh sama.",
            status_code=400,
        )

    await _validate_division_in_project(
        db, ctx.project.id, from_division_id
    )
    await _validate_division_in_project(
        db, ctx.project.id, payload.to_division_id
    )

    task = Task(
        project_id=ctx.project.id,
        division_id=payload.to_division_id,
        title=payload.title.strip(),
        description=payload.description,
        priority=payload.priority.value,
        status=TaskStatus.REQUESTED.value,
        due_at=payload.due_at,
        source_type="task_request",
        created_by=ctx.user.id,
    )
    db.add(task)
    await db.flush()

    req = TaskRequest(
        project_id=ctx.project.id,
        task_id=task.id,
        from_division_id=from_division_id,
        to_division_id=payload.to_division_id,
        requested_by=ctx.user.id,
        status="requested",
    )
    db.add(req)
    await db.flush()
    task.source_id = req.id

    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="task_request.create",
        resource_type="task_request",
        resource_id=req.id,
        summary={
            "from_division_id": str(from_division_id),
            "to_division_id": str(payload.to_division_id),
        },
    )
    await db.commit()
    await db.refresh(req)
    return req


async def respond_task_request(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    request_id: uuid.UUID,
    payload: RespondTaskRequestPayload,
) -> TaskRequest:
    req = await db.scalar(
        select(TaskRequest).where(
            TaskRequest.id == request_id,
            TaskRequest.project_id == ctx.project.id,
        )
    )
    if req is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Permintaan tugas tidak ditemukan.",
            status_code=404,
        )
    if req.status != "requested":
        raise AppError(
            code=ErrorCode.INVALID_STATE_TRANSITION,
            message="Permintaan tugas sudah direspons sebelumnya.",
            status_code=409,
        )

    is_target_coord = (
        ctx.role == ProjectRole.DIVISION_COORDINATOR and ctx.division_id == req.to_division_id
    )
    if ctx.role != ProjectRole.PROJECT_LEADER and not is_target_coord:
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Hanya Koordinator divisi tujuan atau Ketua yang dapat merespons permintaan.",
            status_code=403,
        )

    task = await db.get(Task, req.task_id)
    now = datetime.now(UTC)
    req.responded_by = ctx.user.id
    req.responded_at = now

    if payload.decision == "accept":
        await _validate_users_in_project(db, ctx.project.id, payload.assignee_ids)
        req.status = "accepted"
        if task is not None:
            task.status = TaskStatus.TODO.value
            for uid in set(payload.assignee_ids):
                db.add(TaskAssignment(project_id=ctx.project.id, task_id=task.id, user_id=uid))
    else:
        if not payload.rejection_reason or not payload.rejection_reason.strip():
            raise AppError(
                code=ErrorCode.VALIDATION_ERROR,
                message="Alasan penolakan wajib diisi.",
                status_code=400,
            )
        req.status = "rejected"
        req.rejection_reason = payload.rejection_reason.strip()
        if task is not None:
            task.status = TaskStatus.CANCELLED.value

    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action=f"task_request.{req.status}",
        resource_type="task_request",
        resource_id=req.id,
    )
    await db.commit()
    await db.refresh(req)
    return req


async def list_task_requests(
    db: AsyncSession,
    *,
    project_id: uuid.UUID,
    to_division_id: uuid.UUID | None = None,
) -> list[TaskRequest]:
    stmt = select(TaskRequest).where(TaskRequest.project_id == project_id)
    if to_division_id is not None:
        stmt = stmt.where(TaskRequest.to_division_id == to_division_id)
    stmt = stmt.order_by(TaskRequest.created_at.desc())
    return list((await db.scalars(stmt)).all())


async def add_task_dependency(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    task_id: uuid.UUID,
    depends_on_task_id: uuid.UUID,
) -> TaskDependency:
    if task_id == depends_on_task_id:
        raise AppError(
            code=ErrorCode.VALIDATION_ERROR,
            message="Tugas tidak dapat bergantung pada dirinya sendiri.",
            status_code=400,
        )
    tasks = (
        await db.scalars(
            select(Task).where(
                Task.project_id == ctx.project.id,
                Task.id.in_([task_id, depends_on_task_id]),
            )
        )
    ).all()
    if len(tasks) != 2:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Tugas atau tugas ketergantungan tidak ditemukan dalam proyek ini.",
            status_code=404,
        )
    existing = await db.scalar(
        select(TaskDependency).where(
            TaskDependency.task_id == task_id,
            TaskDependency.depends_on_task_id == depends_on_task_id,
        )
    )
    if existing is not None:
        return existing

    dep = TaskDependency(
        project_id=ctx.project.id,
        task_id=task_id,
        depends_on_task_id=depends_on_task_id,
    )
    db.add(dep)
    await db.commit()
    await db.refresh(dep)
    return dep


async def list_deliverables(
    db: AsyncSession,
    *,
    project_id: uuid.UUID,
    division_id: uuid.UUID | None = None,
) -> list[DivisionDeliverable]:
    stmt = select(DivisionDeliverable).where(
        DivisionDeliverable.project_id == project_id
    )

    if division_id is not None:
        stmt = stmt.where(DivisionDeliverable.division_id == division_id)

    stmt = stmt.order_by(DivisionDeliverable.title.asc())
    return list((await db.scalars(stmt)).all())


async def create_deliverable(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    payload: CreateDeliverableRequest,
) -> DivisionDeliverable:
    await _validate_division_in_project(db, ctx.project.id, payload.division_id)
    item = DivisionDeliverable(
        project_id=ctx.project.id,
        division_id=payload.division_id,
        module_key=payload.module_key.value,
        title=payload.title.strip(),
    )
    db.add(item)
    await db.commit()
    await db.refresh(item)
    return item



async def delete_deliverable(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    deliverable_id: uuid.UUID,
) -> None:
    item = await db.scalar(
        select(DivisionDeliverable).where(
            DivisionDeliverable.id == deliverable_id,
            DivisionDeliverable.project_id == ctx.project.id,
        )
    )
    if item is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Deliverable tidak ditemukan.",
            status_code=404,
        )
    if (
        ctx.role == ProjectRole.DIVISION_COORDINATOR
        and (ctx.division_id is None or item.division_id != ctx.division_id)
    ):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak dapat menghapus deliverable divisi lain.",
            status_code=403,
        )
    await db.delete(item)
    await db.commit()


async def update_deliverable(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    deliverable_id: uuid.UUID,
    is_fulfilled: bool,
) -> DivisionDeliverable:
    item = await db.scalar(
        select(DivisionDeliverable).where(
            DivisionDeliverable.id == deliverable_id,
            DivisionDeliverable.project_id == ctx.project.id,
        )
    )
    if item is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Deliverable tidak ditemukan.",
            status_code=404,
        )

    if (
        ctx.role
        in {
            ProjectRole.DIVISION_COORDINATOR,
            ProjectRole.DIVISION_MEMBER,
        }
        and (
            ctx.division_id is None
            or item.division_id != ctx.division_id
        )
    ):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak dapat mengubah deliverable divisi lain.",
            status_code=403,
        )

    item.is_fulfilled = is_fulfilled
    item.fulfilled_at = datetime.now(UTC) if is_fulfilled else None
    item.fulfilled_by = ctx.user.id if is_fulfilled else None

    await db.commit()
    await db.refresh(item)
    return item


async def delete_deliverable(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    deliverable_id: uuid.UUID,
) -> None:
    item = await db.scalar(
        select(DivisionDeliverable).where(
            DivisionDeliverable.id == deliverable_id,
            DivisionDeliverable.project_id == ctx.project.id,
        )
    )
    if item is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Deliverable tidak ditemukan.",
            status_code=404,
        )
    if (
        ctx.role == ProjectRole.DIVISION_COORDINATOR
        and (ctx.division_id is None or item.division_id != ctx.division_id)
    ):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak dapat menghapus deliverable divisi lain.",
            status_code=403,
        )
    await db.delete(item)
    await db.commit()


async def compute_project_progress(
    db: AsyncSession,
    *,
    project_id: uuid.UUID,
) -> dict[str, object]:
    """Deterministic progress calculation (README.md §22.1 & REQUIREMENT.md FR-05).

    Formula:
      ((completed_checklists + fulfilled_deliverables)
       / (total_checklists + total_deliverables)) * 100
    Cancelled tasks are excluded. Zero denominator safely returns 0.0 (never NaN).
    """
    divisions = (
        await db.scalars(
            select(Division)
            .where(Division.project_id == project_id, Division.status == "active")
            .order_by(Division.created_at.asc())
        )
    ).all()

    enabled_mod_rows = (
        await db.scalars(
            select(DivisionModule).where(
                DivisionModule.project_id == project_id,
                DivisionModule.is_enabled.is_(True),
            )
        )
    ).all()
    enabled_by_div: dict[uuid.UUID, set[str]] = {}
    for row in enabled_mod_rows:
        enabled_by_div.setdefault(row.division_id, set()).add(row.module_key)

    tasks = (
        await db.scalars(
            select(Task).where(
                Task.project_id == project_id,
                Task.status != TaskStatus.CANCELLED.value,
            )
        )
    ).all()
    task_div_map = {t.id: t.division_id for t in tasks}

    checklists = (
        await db.scalars(
            select(TaskChecklistItem).where(TaskChecklistItem.project_id == project_id)
        )
    ).all()

    deliverables = (
        await db.scalars(
            select(DivisionDeliverable).where(DivisionDeliverable.project_id == project_id)
        )
    ).all()

    # Active blockers: tasks that other non-done tasks depend on, and are not yet done
    deps = (
        await db.scalars(select(TaskDependency).where(TaskDependency.project_id == project_id))
    ).all()
    task_status_map = {t.id: t.status for t in tasks}
    blocker_ids = sorted(
        {
            str(d.depends_on_task_id)
            for d in deps
            if task_status_map.get(d.depends_on_task_id) not in {TaskStatus.DONE.value, None}
            and task_status_map.get(d.task_id) not in {TaskStatus.DONE.value, None}
        }
    )

    pending_requests = (
        await db.scalar(
            select(func.count(TaskRequest.id)).where(
                TaskRequest.project_id == project_id,
                TaskRequest.status == "requested",
            )
        )
        or 0
    )

    div_results: list[dict[str, object]] = []
    grand_done = 0
    grand_total = 0

    for div in divisions:
        div_checklists = [c for c in checklists if task_div_map.get(c.task_id) == div.id]
        done_chk = sum(1 for c in div_checklists if c.is_done)
        tot_chk = len(div_checklists)

        # Only count deliverables attached to currently enabled modules of this division
        active_mods = enabled_by_div.get(div.id, set())
        div_delivs = [
            d for d in deliverables if d.division_id == div.id and d.module_key in active_mods
        ]
        done_deliv = sum(1 for d in div_delivs if d.is_fulfilled)
        tot_deliv = len(div_delivs)

        denom = tot_chk + tot_deliv
        num = done_chk + done_deliv
        pct = round((num / denom) * 100.0, 2) if denom > 0 else 0.0

        grand_done += num
        grand_total += denom

        div_results.append(
            {
                "division_id": str(div.id),
                "division_name": div.name,
                "function_tags": list(div.function_tags or []),
                "completed_checklists": done_chk,
                "total_checklists": tot_chk,
                "fulfilled_deliverables": done_deliv,
                "total_deliverables": tot_deliv,
                "progress_percent": pct,
                "has_items": denom > 0,
            }
        )

    overall_pct = round((grand_done / grand_total) * 100.0, 2) if grand_total > 0 else 0.0
    return {
        "project_id": str(project_id),
        "overall_progress_percent": overall_pct,
        "total_completed_items": grand_done,
        "total_items": grand_total,
        "pending_task_requests": pending_requests,
        "blocker_task_ids": blocker_ids,
        "divisions": div_results,
    }
