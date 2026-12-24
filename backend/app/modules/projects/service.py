import uuid
from datetime import UTC, datetime

from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import AppError, ErrorCode
from app.core.permissions import ProjectRole
from app.modules.audit.service import record_audit
from app.modules.auth.models import User
from app.modules.divisions.models import Division, DivisionModule, DivisionStructureLog
from app.modules.projects.models import Project, ProjectMember
from app.modules.projects.schemas import (
    CreateProjectRequest,
    ProjectMemberOut,
    ProjectOut,
    ProjectSwitcherItemOut,
    UpdateMemberRequest,
    UpdateProjectRequest,
)
from app.modules.projects.templates import PROJECT_TEMPLATES


async def list_user_projects(
    db: AsyncSession,
    *,
    user_id: uuid.UUID,
    status_filter: str | None = None,
) -> list[ProjectSwitcherItemOut]:
    user = await db.get(User, user_id)
    if user is not None and (
        (user.email or "").lower() == "admin@aiem.app"
        or (user.username or "").lower() == "admin"
    ):
        p_stmt = select(Project).order_by(Project.updated_at.desc())
        if status_filter in {"active", "archived"}:
            p_stmt = p_stmt.where(Project.status == status_filter)
        projects = (await db.scalars(p_stmt)).all()
        return [
            ProjectSwitcherItemOut(
                project=ProjectOut.model_validate(proj),
                my_role=ProjectRole.PROJECT_LEADER,
                my_division_id=None,
            )
            for proj in projects
        ]

    stmt = (
        select(Project, ProjectMember)
        .join(ProjectMember, ProjectMember.project_id == Project.id)
        .where(
            ProjectMember.user_id == user_id,
            ProjectMember.status == "active",
        )
        .order_by(Project.updated_at.desc())
    )
    if status_filter in {"active", "archived"}:
        stmt = stmt.where(Project.status == status_filter)

    rows = (await db.execute(stmt)).all()
    return [
        ProjectSwitcherItemOut(
            project=ProjectOut.model_validate(proj),
            my_role=ProjectRole(member.role),
            my_division_id=member.division_id,
        )
        for proj, member in rows
    ]


async def create_project(
    db: AsyncSession,
    *,
    actor_user_id: uuid.UUID,
    payload: CreateProjectRequest,
) -> Project:
    if payload.template_key not in PROJECT_TEMPLATES:
        raise AppError(
            code=ErrorCode.VALIDATION_ERROR,
            message="Template proyek tidak dikenal.",
            status_code=400,
        )

    project = Project(
        name=payload.name.strip(),
        description=payload.description,
        event_date=payload.event_date,
        location_text=payload.location_text,
        location_lat=payload.location_lat,
        location_lng=payload.location_lng,
        template_key=payload.template_key,
        status="active",
        created_by=actor_user_id,
    )
    db.add(project)
    await db.flush()

    # Creator automatically becomes Project Leader
    leader_member = ProjectMember(
        project_id=project.id,
        user_id=actor_user_id,
        role=ProjectRole.PROJECT_LEADER.value,
        division_id=None,
        status="active",
    )
    db.add(leader_member)

    # Create starter divisions from template or custom_divisions
    if payload.custom_divisions:
        for custom in payload.custom_divisions:
            div = Division(
                project_id=project.id,
                name=custom.name.strip(),
                function_tags=[t.value for t in custom.function_tags],
                status="active",
            )
            db.add(div)
            await db.flush()
            for mod in set(custom.modules):
                db.add(
                    DivisionModule(
                        project_id=project.id,
                        division_id=div.id,
                        module_key=mod.value,
                        is_enabled=True,
                    )
                )
    else:
        tpl = PROJECT_TEMPLATES[payload.template_key]
        for spec in tpl.divisions:
            div = Division(
                project_id=project.id,
                name=spec.name,
                function_tags=[t.value for t in spec.function_tags],
                status="active",
            )
            db.add(div)
            await db.flush()
            for mod in set(spec.modules):
                db.add(
                    DivisionModule(
                        project_id=project.id,
                        division_id=div.id,
                        module_key=mod.value,
                        is_enabled=True,
                    )
                )

    record_audit(
        db,
        actor_user_id=actor_user_id,
        project_id=project.id,
        action="project.create",
        resource_type="project",
        resource_id=project.id,
        summary={"template_key": payload.template_key, "name": project.name},
    )
    await db.commit()
    await db.refresh(project)
    return project


async def update_project(
    db: AsyncSession,
    *,
    project: Project,
    actor_user_id: uuid.UUID,
    payload: UpdateProjectRequest,
) -> Project:
    if payload.expected_version is not None and payload.expected_version != project.version:
        raise AppError(
            code=ErrorCode.VERSION_CONFLICT,
            message="Proyek telah diperbarui oleh pengguna lain. Muat ulang data terbaru.",
            status_code=409,
        )

    updates = payload.model_dump(exclude_unset=True, exclude={"expected_version"})
    for field, value in updates.items():
        setattr(project, field, value.strip() if isinstance(value, str) else value)
    project.version += 1

    record_audit(
        db,
        actor_user_id=actor_user_id,
        project_id=project.id,
        action="project.update",
        resource_type="project",
        resource_id=project.id,
        summary={"fields": list(updates.keys()), "version": project.version},
    )
    await db.commit()
    await db.refresh(project)
    return project


async def archive_project(
    db: AsyncSession,
    *,
    project: Project,
    actor_user_id: uuid.UUID,
) -> Project:
    if project.status == "archived":
        raise AppError(
            code=ErrorCode.INVALID_STATE_TRANSITION,
            message="Proyek sudah dalam status arsip.",
            status_code=409,
        )
    project.status = "archived"
    project.archived_at = datetime.now(UTC)
    project.version += 1
    record_audit(
        db,
        actor_user_id=actor_user_id,
        project_id=project.id,
        action="project.archive",
        resource_type="project",
        resource_id=project.id,
    )
    await db.commit()
    await db.refresh(project)
    return project


async def restore_project(
    db: AsyncSession,
    *,
    project: Project,
    actor_user_id: uuid.UUID,
) -> Project:
    if project.status != "archived":
        raise AppError(
            code=ErrorCode.INVALID_STATE_TRANSITION,
            message="Proyek tidak dalam status arsip.",
            status_code=409,
        )
    project.status = "active"
    project.archived_at = None
    project.version += 1
    record_audit(
        db,
        actor_user_id=actor_user_id,
        project_id=project.id,
        action="project.restore",
        resource_type="project",
        resource_id=project.id,
    )
    await db.commit()
    await db.refresh(project)
    return project


async def list_project_members(
    db: AsyncSession,
    *,
    project_id: uuid.UUID,
) -> list[ProjectMemberOut]:
    stmt = (
        select(ProjectMember, User)
        .join(User, User.id == ProjectMember.user_id)
        .where(
            ProjectMember.project_id == project_id,
            ProjectMember.status == "active",
        )
        .order_by(ProjectMember.joined_at.asc())
    )
    rows = (await db.execute(stmt)).all()
    return [
        ProjectMemberOut(
            id=m.id,
            project_id=m.project_id,
            user_id=m.user_id,
            user_email=u.email,
            user_full_name=u.full_name,
            role=ProjectRole(m.role),
            division_id=m.division_id,
            status=m.status,
            joined_at=m.joined_at,
        )
        for m, u in rows
    ]


async def update_project_member(
    db: AsyncSession,
    *,
    project_id: uuid.UUID,
    member_id: uuid.UUID,
    actor_user_id: uuid.UUID,
    payload: UpdateMemberRequest,
) -> ProjectMember:
    member = await db.scalar(
        select(ProjectMember).where(
            ProjectMember.id == member_id,
            ProjectMember.project_id == project_id,
            ProjectMember.status == "active",
        )
    )
    if member is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Anggota proyek tidak ditemukan.",
            status_code=404,
        )

    if payload.division_id is not None:
        div = await db.scalar(
            select(Division).where(
                Division.id == payload.division_id,
                Division.project_id == project_id,
                Division.status == "active",
            )
        )
        if div is None:
            raise AppError(
                code=ErrorCode.RESOURCE_NOT_FOUND,
                message="Divisi tujuan tidak ditemukan dalam proyek ini.",
                status_code=404,
            )

    if (
        payload.role is not None
        and member.role == ProjectRole.PROJECT_LEADER.value
        and payload.role != ProjectRole.PROJECT_LEADER
    ):
        leader_count = await db.scalar(
            select(func.count(ProjectMember.id)).where(
                ProjectMember.project_id == project_id,
                ProjectMember.role == ProjectRole.PROJECT_LEADER.value,
                ProjectMember.status == "active",
            )
        )
        if (leader_count or 0) <= 1:
            raise AppError(
                code=ErrorCode.INVALID_STATE_TRANSITION,
                message="Ketua Pelaksana terakhir tidak dapat diturunkan tanpa serah terima peran.",
                status_code=409,
            )

    old_role = member.role
    old_div = member.division_id
    if payload.role is not None:
        member.role = payload.role.value
    if "division_id" in payload.model_fields_set:
        member.division_id = payload.division_id

    record_audit(
        db,
        actor_user_id=actor_user_id,
        project_id=project_id,
        action="member.update",
        resource_type="project_member",
        resource_id=member.id,
        summary={
            "old_role": old_role,
            "new_role": member.role,
            "old_division_id": str(old_div) if old_div else None,
            "new_division_id": str(member.division_id) if member.division_id else None,
        },
    )
    await db.commit()
    await db.refresh(member)
    return member


async def remove_project_member(
    db: AsyncSession,
    *,
    project_id: uuid.UUID,
    member_id: uuid.UUID,
    actor_user_id: uuid.UUID,
) -> None:
    member = await db.scalar(
        select(ProjectMember).where(
            ProjectMember.id == member_id,
            ProjectMember.project_id == project_id,
            ProjectMember.status == "active",
        )
    )
    if member is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Anggota proyek tidak ditemukan.",
            status_code=404,
        )

    if member.role == ProjectRole.PROJECT_LEADER.value:
        leader_count = await db.scalar(
            select(func.count(ProjectMember.id)).where(
                ProjectMember.project_id == project_id,
                ProjectMember.role == ProjectRole.PROJECT_LEADER.value,
                ProjectMember.status == "active",
            )
        )
        if (leader_count or 0) <= 1:
            raise AppError(
                code=ErrorCode.INVALID_STATE_TRANSITION,
                message=(
                    "Ketua Pelaksana tidak dapat keluar tanpa menyelesaikan "
                    "proyek atau menyerahkan peran."
                ),
                status_code=409,
            )

    member.status = "removed"
    record_audit(
        db,
        actor_user_id=actor_user_id,
        project_id=project_id,
        action="member.remove",
        resource_type="project_member",
        resource_id=member.id,
    )
    await db.commit()


async def move_member_division(
    db: AsyncSession,
    *,
    project_id: uuid.UUID,
    member_id: uuid.UUID,
    target_division_id: uuid.UUID | None,
    actor_user_id: uuid.UUID,
) -> ProjectMember:
    member = await db.scalar(
        select(ProjectMember).where(
            ProjectMember.id == member_id,
            ProjectMember.project_id == project_id,
            ProjectMember.status == "active",
        )
    )
    if member is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Anggota proyek tidak ditemukan.",
            status_code=404,
        )

    if target_division_id is not None:
        target = await db.scalar(
            select(Division).where(
                Division.id == target_division_id,
                Division.project_id == project_id,
                Division.status == "active",
            )
        )
        if target is None:
            raise AppError(
                code=ErrorCode.RESOURCE_NOT_FOUND,
                message="Divisi tujuan tidak ditemukan.",
                status_code=404,
            )

    source_division_id = member.division_id
    member.division_id = target_division_id

    db.add(
        DivisionStructureLog(
            project_id=project_id,
            operation="move_member",
            actor_user_id=actor_user_id,
            source_division_id=source_division_id,
            target_division_id=target_division_id,
            details_json={"member_id": str(member.id), "user_id": str(member.user_id)},
        )
    )
    record_audit(
        db,
        actor_user_id=actor_user_id,
        project_id=project_id,
        action="division.move_member",
        resource_type="project_member",
        resource_id=member.id,
    )
    await db.commit()
    await db.refresh(member)
    return member
