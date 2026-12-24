import uuid
from collections.abc import Callable, Coroutine
from dataclasses import dataclass
from datetime import UTC, datetime
from typing import Any

from fastapi import Depends
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import AppError, ErrorCode
from app.core.permissions import ModuleKey, Permission, ProjectRole, resolve_permissions
from app.core.security import decode_access_token
from app.db.session import get_db
from app.modules.auth.models import AuthSession, User
from app.modules.divisions.models import DivisionModule
from app.modules.projects.models import Project, ProjectMember

_bearer = HTTPBearer(auto_error=False)


def _as_utc(dt: datetime) -> datetime:
    return dt if dt.tzinfo is not None else dt.replace(tzinfo=UTC)


@dataclass(frozen=True)
class AuthenticatedPrincipal:
    user: User
    session_id: uuid.UUID


@dataclass(frozen=True)
class ProjectContext:
    user: User
    session_id: uuid.UUID
    project: Project
    membership: ProjectMember
    role: ProjectRole
    division_id: uuid.UUID | None
    enabled_modules: set[ModuleKey]
    permissions: set[Permission]


async def get_current_principal(
    credentials: HTTPAuthorizationCredentials | None = Depends(_bearer),
    db: AsyncSession = Depends(get_db),
) -> AuthenticatedPrincipal:
    if credentials is None or credentials.scheme.lower() != "bearer":
        raise AppError(
            code=ErrorCode.AUTHENTICATION_REQUIRED,
            message="Autentikasi diperlukan.",
            status_code=401,
        )

    payload = decode_access_token(credentials.credentials)
    try:
        user_id = uuid.UUID(payload["sub"])
        session_id = uuid.UUID(payload["sid"])
    except ValueError as exc:
        raise AppError(
            code=ErrorCode.AUTHENTICATION_REQUIRED,
            message="Token autentikasi tidak valid.",
            status_code=401,
        ) from exc

    session = await db.get(AuthSession, session_id)
    now = datetime.now(UTC)
    if (
        session is None
        or session.user_id != user_id
        or session.revoked_at is not None
        or _as_utc(session.expires_at) <= now
    ):
        raise AppError(
            code=ErrorCode.AUTHENTICATION_REQUIRED,
            message="Sesi tidak aktif atau telah dicabut.",
            status_code=401,
        )

    user = await db.get(User, user_id)
    if user is None or not user.is_active:
        raise AppError(
            code=ErrorCode.AUTHENTICATION_REQUIRED,
            message="Akun tidak aktif.",
            status_code=401,
        )

    return AuthenticatedPrincipal(user=user, session_id=session_id)


def is_super_admin(user: User) -> bool:
    return (user.email or "").lower() == "admin@aiem.app" or (
        user.username or ""
    ).lower() == "admin"


async def require_super_admin(
    principal: AuthenticatedPrincipal = Depends(get_current_principal),
) -> AuthenticatedPrincipal:
    if not is_super_admin(principal.user):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Halaman ini hanya dapat diakses oleh Administrator AIEM.",
            status_code=403,
        )
    return principal


async def get_project_context(
    project_id: uuid.UUID,
    principal: AuthenticatedPrincipal = Depends(get_current_principal),
    db: AsyncSession = Depends(get_db),
) -> ProjectContext:
    """Enforce strict project-level isolation on every project-scoped endpoint."""
    project = await db.get(Project, project_id)
    if project is None:
        raise AppError(
            code=ErrorCode.PROJECT_ACCESS_DENIED,
            message="Anda tidak memiliki akses ke proyek ini.",
            status_code=403,
        )

    membership = await db.scalar(
        select(ProjectMember).where(
            ProjectMember.project_id == project_id,
            ProjectMember.user_id == principal.user.id,
            ProjectMember.status == "active",
        )
    )
    if membership is None:
        if is_super_admin(principal.user):
            virtual_membership = ProjectMember(
                id=uuid.uuid4(),
                project_id=project_id,
                user_id=principal.user.id,
                role=ProjectRole.PROJECT_LEADER.value,
                division_id=None,
                status="active",
            )
            all_modules = set(ModuleKey)
            return ProjectContext(
                user=principal.user,
                session_id=principal.session_id,
                project=project,
                membership=virtual_membership,
                role=ProjectRole.PROJECT_LEADER,
                division_id=None,
                enabled_modules=all_modules,
                permissions=resolve_permissions(ProjectRole.PROJECT_LEADER, all_modules),
            )
        # Never reveal whether project_id exists to non-members (anti-IDOR/enumeration)
        raise AppError(
            code=ErrorCode.PROJECT_ACCESS_DENIED,
            message="Anda tidak memiliki akses ke proyek ini.",
            status_code=403,
        )

    enabled_modules: set[ModuleKey] = set()
    if membership.division_id is not None:
        rows = (
            await db.scalars(
                select(DivisionModule).where(
                    DivisionModule.project_id == project_id,
                    DivisionModule.division_id == membership.division_id,
                    DivisionModule.is_enabled.is_(True),
                )
            )
        ).all()
        for row in rows:
            try:
                enabled_modules.add(ModuleKey(row.module_key))
            except ValueError:
                continue

    role = ProjectRole(membership.role)
    permissions = resolve_permissions(role, enabled_modules)
    return ProjectContext(
        user=principal.user,
        session_id=principal.session_id,
        project=project,
        membership=membership,
        role=role,
        division_id=membership.division_id,
        enabled_modules=enabled_modules,
        permissions=permissions,
    )


def require_permission(
    permission: Permission,
) -> Callable[..., Coroutine[Any, Any, ProjectContext]]:
    async def _checker(
        ctx: ProjectContext = Depends(get_project_context),
    ) -> ProjectContext:
        if permission not in ctx.permissions:
            raise AppError(
                code=ErrorCode.PERMISSION_DENIED,
                message="Anda tidak memiliki izin untuk melakukan aksi ini.",
                status_code=403,
            )
        return ctx

    return _checker
