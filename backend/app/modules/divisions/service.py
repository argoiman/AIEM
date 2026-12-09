import uuid
from datetime import UTC, datetime

from sqlalchemy import select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import AppError, ErrorCode
from app.core.permissions import ModuleKey
from app.modules.audit.service import record_audit
from app.modules.divisions.models import Division, DivisionModule, DivisionStructureLog
from app.modules.divisions.schemas import (
    CreateDivisionRequest,
    DivisionOut,
    MergeDivisionRequest,
    SplitDivisionRequest,
    UpdateDivisionRequest,
)
from app.modules.meeting_notes.models import MeetingActionItem, MeetingNote, MeetingNoteSection
from app.modules.projects.models import ProjectMember
from app.modules.tasks.models import DivisionDeliverable, Task


async def _get_enabled_modules_map(
    db: AsyncSession,
    project_id: uuid.UUID,
) -> dict[uuid.UUID, list[str]]:
    rows = (
        await db.scalars(
            select(DivisionModule).where(
                DivisionModule.project_id == project_id,
                DivisionModule.is_enabled.is_(True),
            )
        )
    ).all()
    mapping: dict[uuid.UUID, list[str]] = {}
    for row in rows:
        mapping.setdefault(row.division_id, []).append(row.module_key)
    for k in mapping:
        mapping[k].sort()
    return mapping


def _to_out(div: Division, modules: list[str]) -> DivisionOut:
    return DivisionOut(
        id=div.id,
        project_id=div.project_id,
        name=div.name,
        function_tags=list(div.function_tags or []),
        status=div.status,
        archived_at=div.archived_at,
        version=div.version,
        enabled_modules=modules,
        created_at=div.created_at,
    )


async def list_divisions(
    db: AsyncSession,
    *,
    project_id: uuid.UUID,
    include_archived: bool = False,
) -> list[DivisionOut]:
    stmt = select(Division).where(Division.project_id == project_id)
    if not include_archived:
        stmt = stmt.where(Division.status == "active")
    stmt = stmt.order_by(Division.created_at.asc())
    divs = (await db.scalars(stmt)).all()
    mod_map = await _get_enabled_modules_map(db, project_id)
    return [_to_out(d, mod_map.get(d.id, [])) for d in divs]


async def create_division(
    db: AsyncSession,
    *,
    project_id: uuid.UUID,
    actor_user_id: uuid.UUID,
    payload: CreateDivisionRequest,
) -> DivisionOut:
    div = Division(
        project_id=project_id,
        name=payload.name.strip(),
        function_tags=[t.value for t in payload.function_tags],
        status="active",
    )
    db.add(div)
    await db.flush()

    mod_keys = sorted({m.value for m in payload.modules})
    for key in mod_keys:
        db.add(
            DivisionModule(
                project_id=project_id,
                division_id=div.id,
                module_key=key,
                is_enabled=True,
            )
        )

    db.add(
        DivisionStructureLog(
            project_id=project_id,
            operation="create",
            actor_user_id=actor_user_id,
            target_division_id=div.id,
            details_json={"name": div.name, "function_tags": div.function_tags},
        )
    )
    record_audit(
        db,
        actor_user_id=actor_user_id,
        project_id=project_id,
        action="division.create",
        resource_type="division",
        resource_id=div.id,
        summary={"name": div.name},
    )
    await db.commit()
    await db.refresh(div)
    return _to_out(div, mod_keys)


async def update_division(
    db: AsyncSession,
    *,
    project_id: uuid.UUID,
    division_id: uuid.UUID,
    actor_user_id: uuid.UUID,
    payload: UpdateDivisionRequest,
) -> DivisionOut:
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
            message="Divisi tidak ditemukan.",
            status_code=404,
        )

    old_name = div.name
    old_tags = list(div.function_tags or [])
    if payload.name is not None:
        div.name = payload.name.strip()
    if payload.function_tags is not None:
        div.function_tags = [t.value for t in payload.function_tags]
    div.version += 1

    db.add(
        DivisionStructureLog(
            project_id=project_id,
            operation="rename",
            actor_user_id=actor_user_id,
            source_division_id=div.id,
            target_division_id=div.id,
            details_json={
                "old_name": old_name,
                "new_name": div.name,
                "old_tags": old_tags,
                "new_tags": div.function_tags,
            },
        )
    )
    record_audit(
        db,
        actor_user_id=actor_user_id,
        project_id=project_id,
        action="division.update",
        resource_type="division",
        resource_id=div.id,
    )
    await db.commit()
    await db.refresh(div)
    mod_map = await _get_enabled_modules_map(db, project_id)
    return _to_out(div, mod_map.get(div.id, []))


async def archive_division(
    db: AsyncSession,
    *,
    project_id: uuid.UUID,
    division_id: uuid.UUID,
    actor_user_id: uuid.UUID,
) -> None:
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
            message="Divisi tidak ditemukan.",
            status_code=404,
        )

    div.status = "archived"
    div.archived_at = datetime.now(UTC)
    div.version += 1

    db.add(
        DivisionStructureLog(
            project_id=project_id,
            operation="archive",
            actor_user_id=actor_user_id,
            source_division_id=div.id,
            details_json={"name": div.name},
        )
    )
    record_audit(
        db,
        actor_user_id=actor_user_id,
        project_id=project_id,
        action="division.archive",
        resource_type="division",
        resource_id=div.id,
    )
    await db.commit()


async def merge_division(
    db: AsyncSession,
    *,
    project_id: uuid.UUID,
    source_division_id: uuid.UUID,
    actor_user_id: uuid.UUID,
    payload: MergeDivisionRequest,
) -> DivisionOut:
    """Merge division A into division B: migrate members & modules, archive A (README §8.5)."""
    if source_division_id == payload.target_division_id:
        raise AppError(
            code=ErrorCode.VALIDATION_ERROR,
            message="Divisi sumber dan tujuan tidak boleh sama.",
            status_code=400,
        )

    source = await db.scalar(
        select(Division).where(
            Division.id == source_division_id,
            Division.project_id == project_id,
            Division.status == "active",
        )
    )
    target = await db.scalar(
        select(Division).where(
            Division.id == payload.target_division_id,
            Division.project_id == project_id,
            Division.status == "active",
        )
    )
    if source is None or target is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Divisi sumber atau tujuan tidak ditemukan.",
            status_code=404,
        )

    # Move all members, tasks, deliverables, and meeting notes from source to target
    await db.execute(
        update(ProjectMember)
        .where(
            ProjectMember.project_id == project_id,
            ProjectMember.division_id == source.id,
        )
        .values(division_id=target.id)
    )
    await db.execute(
        update(Task)
        .where(Task.project_id == project_id, Task.division_id == source.id)
        .values(division_id=target.id)
    )
    await db.execute(
        update(DivisionDeliverable)
        .where(
            DivisionDeliverable.project_id == project_id,
            DivisionDeliverable.division_id == source.id,
        )
        .values(division_id=target.id)
    )
    await db.execute(
        update(MeetingNote)
        .where(MeetingNote.project_id == project_id, MeetingNote.division_id == source.id)
        .values(division_id=target.id)
    )
    await db.execute(
        update(MeetingNoteSection)
        .where(
            MeetingNoteSection.project_id == project_id,
            MeetingNoteSection.division_id == source.id,
        )
        .values(division_id=target.id)
    )
    await db.execute(
        update(MeetingActionItem)
        .where(
            MeetingActionItem.project_id == project_id,
            MeetingActionItem.division_id == source.id,
        )
        .values(division_id=target.id)
    )

    # Merge function_tags into target
    merged_tags = sorted(set(target.function_tags or []) | set(source.function_tags or []))
    target.function_tags = merged_tags
    target.version += 1

    # Merge enabled modules from source to target
    src_mods = (
        await db.scalars(
            select(DivisionModule).where(
                DivisionModule.division_id == source.id,
                DivisionModule.is_enabled.is_(True),
            )
        )
    ).all()
    tgt_mods = {
        m.module_key: m
        for m in (
            await db.scalars(
                select(DivisionModule).where(DivisionModule.division_id == target.id)
            )
        ).all()
    }
    for sm in src_mods:
        if sm.module_key in tgt_mods:
            tgt_mods[sm.module_key].is_enabled = True
        else:
            db.add(
                DivisionModule(
                    project_id=project_id,
                    division_id=target.id,
                    module_key=sm.module_key,
                    is_enabled=True,
                )
            )

    # Archive source division (never hard-delete)
    source.status = "archived"
    source.archived_at = datetime.now(UTC)
    source.version += 1

    db.add(
        DivisionStructureLog(
            project_id=project_id,
            operation="merge",
            actor_user_id=actor_user_id,
            source_division_id=source.id,
            target_division_id=target.id,
            details_json={"source_name": source.name, "target_name": target.name},
        )
    )
    record_audit(
        db,
        actor_user_id=actor_user_id,
        project_id=project_id,
        action="division.merge",
        resource_type="division",
        resource_id=target.id,
        summary={"merged_from": str(source.id)},
    )
    await db.commit()
    await db.refresh(target)
    mod_map = await _get_enabled_modules_map(db, project_id)
    return _to_out(target, mod_map.get(target.id, []))


async def split_division(
    db: AsyncSession,
    *,
    project_id: uuid.UUID,
    source_division_id: uuid.UUID,
    actor_user_id: uuid.UUID,
    payload: SplitDivisionRequest,
) -> DivisionOut:
    """Create a new division and move selected members from source division (README §8.5)."""
    source = await db.scalar(
        select(Division).where(
            Division.id == source_division_id,
            Division.project_id == project_id,
            Division.status == "active",
        )
    )
    if source is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Divisi sumber tidak ditemukan.",
            status_code=404,
        )

    new_div = Division(
        project_id=project_id,
        name=payload.new_name.strip(),
        function_tags=[t.value for t in payload.function_tags],
        status="active",
    )
    db.add(new_div)
    await db.flush()

    mod_keys = sorted({m.value for m in payload.modules})
    for key in mod_keys:
        db.add(
            DivisionModule(
                project_id=project_id,
                division_id=new_div.id,
                module_key=key,
                is_enabled=True,
            )
        )

    if payload.member_ids:
        await db.execute(
            update(ProjectMember)
            .where(
                ProjectMember.project_id == project_id,
                ProjectMember.division_id == source.id,
                ProjectMember.id.in_(payload.member_ids),
            )
            .values(division_id=new_div.id)
        )

    db.add(
        DivisionStructureLog(
            project_id=project_id,
            operation="split",
            actor_user_id=actor_user_id,
            source_division_id=source.id,
            target_division_id=new_div.id,
            details_json={
                "source_name": source.name,
                "new_name": new_div.name,
                "moved_member_count": len(payload.member_ids),
            },
        )
    )
    record_audit(
        db,
        actor_user_id=actor_user_id,
        project_id=project_id,
        action="division.split",
        resource_type="division",
        resource_id=new_div.id,
        summary={"split_from": str(source.id)},
    )
    await db.commit()
    await db.refresh(new_div)
    return _to_out(new_div, mod_keys)


async def set_division_module(
    db: AsyncSession,
    *,
    project_id: uuid.UUID,
    division_id: uuid.UUID,
    module_key: ModuleKey,
    is_enabled: bool,
    actor_user_id: uuid.UUID,
) -> DivisionOut:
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
            message="Divisi tidak ditemukan.",
            status_code=404,
        )

    existing = await db.scalar(
        select(DivisionModule).where(
            DivisionModule.division_id == division_id,
            DivisionModule.module_key == module_key.value,
        )
    )
    if existing is None:
        db.add(
            DivisionModule(
                project_id=project_id,
                division_id=division_id,
                module_key=module_key.value,
                is_enabled=is_enabled,
            )
        )
    else:
        existing.is_enabled = is_enabled

    record_audit(
        db,
        actor_user_id=actor_user_id,
        project_id=project_id,
        action="division.module.set",
        resource_type="division_module",
        resource_id=division_id,
        summary={"module_key": module_key.value, "is_enabled": is_enabled},
    )
    await db.commit()
    mod_map = await _get_enabled_modules_map(db, project_id)
    return _to_out(div, mod_map.get(div.id, []))


async def list_structure_logs(
    db: AsyncSession,
    *,
    project_id: uuid.UUID,
) -> list[DivisionStructureLog]:
    stmt = (
        select(DivisionStructureLog)
        .where(DivisionStructureLog.project_id == project_id)
        .order_by(DivisionStructureLog.created_at.desc())
        .limit(100)
    )
    return list((await db.scalars(stmt)).all())
