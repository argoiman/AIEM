import uuid

from fastapi import APIRouter, Depends, status
from pydantic import BaseModel, EmailStr, Field
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import AuthenticatedPrincipal, is_super_admin, require_super_admin
from app.core.errors import AppError, ErrorCode
from app.core.permissions import ProjectRole
from app.core.schemas import ok
from app.core.security import hash_password
from app.db.session import get_db
from app.modules.ai.models import AIJob
from app.modules.audit.service import record_audit
from app.modules.auth.models import User
from app.modules.divisions.models import Division
from app.modules.documents.models import ProjectDocument
from app.modules.projects.models import Project, ProjectMember
from app.modules.tasks.models import Task

router = APIRouter(prefix="/admin", tags=["Super Admin"])


class AdminCreateUserRequest(BaseModel):
    full_name: str = Field(min_length=2, max_length=150)
    email: EmailStr
    username: str | None = Field(default=None, min_length=2, max_length=80)
    password: str = Field(min_length=6, max_length=128)


class AdminUpdateUserRequest(BaseModel):
    full_name: str | None = Field(default=None, min_length=2, max_length=150)
    is_active: bool | None = None
    new_password: str | None = Field(default=None, min_length=6, max_length=128)


class AdminUpdateProjectRequest(BaseModel):
    name: str | None = Field(default=None, min_length=2, max_length=200)
    status: str | None = Field(default=None, pattern="^(active|archived)$")
    location_text: str | None = Field(default=None, max_length=255)


class AdminUpdateMemberRoleRequest(BaseModel):
    role: ProjectRole
    division_id: uuid.UUID | None = None


class AdminAddProjectMemberRequest(BaseModel):
    user_id: uuid.UUID
    role: ProjectRole
    division_id: uuid.UUID | None = None


@router.get("/overview")
async def admin_overview(
    _: AuthenticatedPrincipal = Depends(require_super_admin),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    total_users = await db.scalar(select(func.count(User.id))) or 0
    active_users = (
        await db.scalar(select(func.count(User.id)).where(User.is_active.is_(True))) or 0
    )
    total_projects = await db.scalar(select(func.count(Project.id))) or 0
    active_projects = (
        await db.scalar(select(func.count(Project.id)).where(Project.status == "active"))
        or 0
    )
    total_divisions = await db.scalar(select(func.count(Division.id))) or 0
    total_tasks = await db.scalar(select(func.count(Task.id))) or 0
    total_docs = await db.scalar(select(func.count(ProjectDocument.id))) or 0
    total_ai_jobs = await db.scalar(select(func.count(AIJob.id))) or 0
    return ok(
        {
            "total_users": int(total_users),
            "active_users": int(active_users),
            "total_projects": int(total_projects),
            "active_projects": int(active_projects),
            "archived_projects": int(total_projects) - int(active_projects),
            "total_divisions": int(total_divisions),
            "total_tasks": int(total_tasks),
            "total_documents": int(total_docs),
            "total_ai_jobs": int(total_ai_jobs),
        }
    )


@router.get("/users")
async def admin_list_users(
    _: AuthenticatedPrincipal = Depends(require_super_admin),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    users = (await db.scalars(select(User).order_by(User.created_at.asc()))).all()
    projects = {p.id: p for p in (await db.scalars(select(Project))).all()}
    divisions = {d.id: d for d in (await db.scalars(select(Division))).all()}
    members = (await db.scalars(select(ProjectMember))).all()

    by_user: dict[uuid.UUID, list[dict[str, object]]] = {}
    for m in members:
        proj = projects.get(m.project_id)
        div = divisions.get(m.division_id) if m.division_id else None
        by_user.setdefault(m.user_id, []).append(
            {
                "membership_id": str(m.id),
                "project_id": str(m.project_id),
                "project_name": proj.name if proj else "-",
                "role": m.role,
                "division_id": str(m.division_id) if m.division_id else None,
                "division_name": div.name if div else "Semua Divisi",
                "status": m.status,
            }
        )

    return ok(
        [
            {
                "id": str(u.id),
                "full_name": u.full_name,
                "email": u.email,
                "username": u.username,
                "is_active": u.is_active,
                "is_super_admin": is_super_admin(u),
                "created_at": u.created_at.isoformat() if u.created_at else None,
                "memberships": by_user.get(u.id, []),
            }
            for u in users
        ]
    )


@router.post("/users", status_code=status.HTTP_201_CREATED)
async def admin_create_user(
    body: AdminCreateUserRequest,
    principal: AuthenticatedPrincipal = Depends(require_super_admin),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    email_norm = str(body.email).strip().lower()
    existing = await db.scalar(select(User).where(User.email == email_norm))
    if existing is not None:
        raise AppError(
            code=ErrorCode.CONFLICT,
            message="Email sudah terdaftar.",
            status_code=409,
        )
    uname = (body.username or email_norm.split("@")[0]).strip().lower()
    existing_u = await db.scalar(select(User).where(User.username == uname))
    if existing_u is not None:
        uname = f"{uname}_{str(uuid.uuid4())[:4]}"

    user = User(
        email=email_norm,
        full_name=body.full_name.strip(),
        username=uname,
        password_hash=hash_password(body.password),
        is_active=True,
    )
    db.add(user)
    await db.flush()
    record_audit(
        db,
        actor_user_id=principal.user.id,
        project_id=None,
        action="admin.user.create",
        resource_type="user",
        resource_id=user.id,
        summary={"email": user.email, "full_name": user.full_name},
    )
    await db.commit()
    return ok(
        {
            "id": str(user.id),
            "full_name": user.full_name,
            "email": user.email,
            "username": user.username,
            "is_active": user.is_active,
        }
    )


@router.patch("/users/{user_id}")
async def admin_update_user(
    user_id: uuid.UUID,
    body: AdminUpdateUserRequest,
    principal: AuthenticatedPrincipal = Depends(require_super_admin),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    user = await db.get(User, user_id)
    if user is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Pengguna tidak ditemukan.",
            status_code=404,
        )
    if body.is_active is False and is_super_admin(user):
        raise AppError(
            code=ErrorCode.VALIDATION_ERROR,
            message="Akun Administrator utama tidak dapat dinonaktifkan.",
            status_code=400,
        )
    if body.full_name is not None:
        user.full_name = body.full_name.strip()
    if body.is_active is not None:
        user.is_active = body.is_active
    if body.new_password is not None:
        user.password_hash = hash_password(body.new_password)

    record_audit(
        db,
        actor_user_id=principal.user.id,
        project_id=None,
        action="admin.user.update",
        resource_type="user",
        resource_id=user.id,
        summary={
            "is_active": user.is_active,
            "password_reset": body.new_password is not None,
        },
    )
    await db.commit()
    return ok(
        {
            "id": str(user.id),
            "full_name": user.full_name,
            "email": user.email,
            "username": user.username,
            "is_active": user.is_active,
        }
    )


@router.get("/projects")
async def admin_list_projects(
    _: AuthenticatedPrincipal = Depends(require_super_admin),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    projects = (
        await db.scalars(select(Project).order_by(Project.created_at.desc()))
    ).all()
    divisions = (await db.scalars(select(Division))).all()
    members = (await db.scalars(select(ProjectMember))).all()
    users = {u.id: u for u in (await db.scalars(select(User))).all()}

    divs_by_proj: dict[uuid.UUID, list[dict[str, object]]] = {}
    div_name_map: dict[uuid.UUID, str] = {}
    for d in divisions:
        div_name_map[d.id] = d.name
        divs_by_proj.setdefault(d.project_id, []).append(
            {"id": str(d.id), "name": d.name, "status": d.status}
        )

    members_by_proj: dict[uuid.UUID, list[dict[str, object]]] = {}
    for m in members:
        u = users.get(m.user_id)
        if u is None:
            continue
        members_by_proj.setdefault(m.project_id, []).append(
            {
                "membership_id": str(m.id),
                "user_id": str(m.user_id),
                "full_name": u.full_name,
                "email": u.email,
                "role": m.role,
                "division_id": str(m.division_id) if m.division_id else None,
                "division_name": div_name_map.get(m.division_id, "Semua Divisi")
                if m.division_id
                else "Semua Divisi",
                "status": m.status,
            }
        )

    return ok(
        [
            {
                "id": str(p.id),
                "name": p.name,
                "template_key": p.template_key,
                "status": p.status,
                "location_text": p.location_text,
                "event_date": p.event_date.isoformat() if p.event_date else None,
                "divisions": divs_by_proj.get(p.id, []),
                "members": members_by_proj.get(p.id, []),
            }
            for p in projects
        ]
    )


@router.patch("/projects/{project_id}")
async def admin_update_project(
    project_id: uuid.UUID,
    body: AdminUpdateProjectRequest,
    principal: AuthenticatedPrincipal = Depends(require_super_admin),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    proj = await db.get(Project, project_id)
    if proj is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Proyek tidak ditemukan.",
            status_code=404,
        )
    if body.name is not None:
        proj.name = body.name.strip()
    if body.status is not None:
        proj.status = body.status
    if body.location_text is not None:
        proj.location_text = body.location_text.strip()

    record_audit(
        db,
        actor_user_id=principal.user.id,
        project_id=proj.id,
        action="admin.project.update",
        resource_type="project",
        resource_id=proj.id,
        summary={"status": proj.status, "name": proj.name},
    )
    await db.commit()
    return ok({"id": str(proj.id), "name": proj.name, "status": proj.status})


@router.delete("/projects/{project_id}")
async def admin_delete_project(
    project_id: uuid.UUID,
    principal: AuthenticatedPrincipal = Depends(require_super_admin),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    proj = await db.get(Project, project_id)
    if proj is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Proyek tidak ditemukan.",
            status_code=404,
        )
    name = proj.name
    await db.delete(proj)
    record_audit(
        db,
        actor_user_id=principal.user.id,
        project_id=None,
        action="admin.project.delete",
        resource_type="project",
        resource_id=project_id,
        summary={"name": name},
    )
    await db.commit()
    return ok({"deleted": True, "id": str(project_id)})


@router.post("/projects/{project_id}/members", status_code=status.HTTP_201_CREATED)
async def admin_add_member(
    project_id: uuid.UUID,
    body: AdminAddProjectMemberRequest,
    principal: AuthenticatedPrincipal = Depends(require_super_admin),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    proj = await db.get(Project, project_id)
    user = await db.get(User, body.user_id)
    if proj is None or user is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Proyek atau pengguna tidak ditemukan.",
            status_code=404,
        )
    existing = await db.scalar(
        select(ProjectMember).where(
            ProjectMember.project_id == project_id,
            ProjectMember.user_id == body.user_id,
        )
    )
    if existing is not None:
        existing.role = body.role.value
        existing.division_id = body.division_id
        existing.status = "active"
        member = existing
    else:
        member = ProjectMember(
            project_id=project_id,
            user_id=body.user_id,
            role=body.role.value,
            division_id=body.division_id,
            status="active",
        )
        db.add(member)

    await db.flush()
    record_audit(
        db,
        actor_user_id=principal.user.id,
        project_id=project_id,
        action="admin.member.upsert",
        resource_type="project_member",
        resource_id=member.id,
        summary={"user_email": user.email, "role": member.role},
    )
    await db.commit()
    return ok(
        {
            "membership_id": str(member.id),
            "project_id": str(project_id),
            "user_id": str(user.id),
            "role": member.role,
            "division_id": str(member.division_id) if member.division_id else None,
            "status": member.status,
        }
    )


@router.patch("/projects/{project_id}/members/{membership_id}/role")
async def admin_update_member_role(
    project_id: uuid.UUID,
    membership_id: uuid.UUID,
    body: AdminUpdateMemberRoleRequest,
    principal: AuthenticatedPrincipal = Depends(require_super_admin),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    member = await db.scalar(
        select(ProjectMember).where(
            ProjectMember.id == membership_id,
            ProjectMember.project_id == project_id,
        )
    )
    if member is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Keanggotaan proyek tidak ditemukan.",
            status_code=404,
        )
    old_role = member.role
    member.role = body.role.value
    member.division_id = body.division_id
    member.status = "active"

    record_audit(
        db,
        actor_user_id=principal.user.id,
        project_id=project_id,
        action="admin.member.role_change",
        resource_type="project_member",
        resource_id=member.id,
        summary={
            "old_role": old_role,
            "new_role": member.role,
            "division_id": str(member.division_id) if member.division_id else None,
        },
    )
    await db.commit()
    return ok(
        {
            "membership_id": str(member.id),
            "project_id": str(project_id),
            "user_id": str(member.user_id),
            "old_role": old_role,
            "role": member.role,
            "division_id": str(member.division_id) if member.division_id else None,
        }
    )


@router.delete("/projects/{project_id}/members/{membership_id}")
async def admin_remove_member(
    project_id: uuid.UUID,
    membership_id: uuid.UUID,
    principal: AuthenticatedPrincipal = Depends(require_super_admin),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    member = await db.scalar(
        select(ProjectMember).where(
            ProjectMember.id == membership_id,
            ProjectMember.project_id == project_id,
        )
    )
    if member is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Keanggotaan proyek tidak ditemukan.",
            status_code=404,
        )
    await db.delete(member)
    record_audit(
        db,
        actor_user_id=principal.user.id,
        project_id=project_id,
        action="admin.member.remove",
        resource_type="project_member",
        resource_id=membership_id,
        summary={"removed": True},
    )
    await db.commit()
    return ok({"deleted": True, "membership_id": str(membership_id)})
