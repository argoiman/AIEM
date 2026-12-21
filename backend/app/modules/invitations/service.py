import uuid
from datetime import UTC, datetime, timedelta

from sqlalchemy import select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext
from app.core.errors import AppError, ErrorCode
from app.core.permissions import ProjectRole
from app.core.security import generate_opaque_token, hash_opaque_token
from app.modules.audit.service import record_audit
from app.modules.divisions.models import Division
from app.modules.invitations.models import Invitation
from app.modules.invitations.schemas import CreateInvitationRequest, InvitationCreatedOut
from app.modules.projects.models import Project, ProjectMember


def _as_utc(dt: datetime) -> datetime:
    return dt if dt.tzinfo is not None else dt.replace(tzinfo=UTC)

async def preview_invitation(
    db: AsyncSession,
    *,
    raw_token: str,
) -> dict[str, object]:
    token_hash = hash_opaque_token(raw_token)
    inv = await db.scalar(
        select(Invitation).where(Invitation.token_hash == token_hash)
    )
    if inv is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Token undangan tidak valid.",
            status_code=404,
        )

    now = datetime.now(UTC)
    if inv.revoked_at is not None or _as_utc(inv.expires_at) <= now:
        raise AppError(
            code=ErrorCode.INVITATION_EXPIRED,
            message="Undangan telah dicabut atau kedaluwarsa.",
            status_code=409,
        )
    if inv.used_at is not None:
        raise AppError(
            code=ErrorCode.INVITATION_ALREADY_USED,
            message="Undangan sudah pernah digunakan.",
            status_code=409,
        )

    project = await db.get(Project, inv.project_id)
    if project is None or project.status != "active":
        raise AppError(
            code=ErrorCode.INVALID_STATE_TRANSITION,
            message="Proyek tidak aktif.",
            status_code=409,
        )

    division = (
        await db.get(Division, inv.division_id)
        if inv.division_id is not None
        else None
    )

    return {
        "project_id": inv.project_id,
        "project_name": project.name,
        "division_id": inv.division_id,
        "division_name": division.name if division else None,
        "target_role": inv.target_role,
        "expires_at": inv.expires_at,
    }

async def create_invitation(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    payload: CreateInvitationRequest,
) -> InvitationCreatedOut:
    """Enforce hierarchical invitation rules (README.md §9 & REQUIREMENT.md FR-04)."""
    if payload.target_role == ProjectRole.PROJECT_LEADER:
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Peran Ketua Pelaksana tidak dapat diundang melalui tautan undangan.",
            status_code=403,
        )

    if ctx.role == ProjectRole.PROJECT_LEADER:
        # Leader can invite field_coordinator, division_coordinator, or division_member
        if (
            payload.target_role
            in {ProjectRole.DIVISION_COORDINATOR, ProjectRole.DIVISION_MEMBER}
            and payload.division_id is None
        ):
            raise AppError(
                code=ErrorCode.VALIDATION_ERROR,
                message="division_id wajib diisi untuk undangan koordinator/anggota divisi.",
                status_code=400,
            )
    elif ctx.role == ProjectRole.DIVISION_COORDINATOR:
        # Coordinator can ONLY invite division_member strictly to their own division
        if payload.target_role != ProjectRole.DIVISION_MEMBER:
            raise AppError(
                code=ErrorCode.PERMISSION_DENIED,
                message="Koordinator Divisi hanya dapat mengundang Anggota Divisi.",
                status_code=403,
            )
        if ctx.division_id is None or payload.division_id != ctx.division_id:
            raise AppError(
                code=ErrorCode.PERMISSION_DENIED,
                message="Koordinator Divisi hanya dapat mengundang anggota ke divisinya sendiri.",
                status_code=403,
            )
    else:
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak memiliki izin membuat undangan.",
            status_code=403,
        )

    if payload.division_id is not None:
        div = await db.scalar(
            select(Division).where(
                Division.id == payload.division_id,
                Division.project_id == ctx.project.id,
                Division.status == "active",
            )
        )
        if div is None:
            raise AppError(
                code=ErrorCode.RESOURCE_NOT_FOUND,
                message="Divisi tujuan tidak ditemukan dalam proyek ini.",
                status_code=404,
            )

    raw_token = generate_opaque_token(36)
    now = datetime.now(UTC)
    inv = Invitation(
        project_id=ctx.project.id,
        division_id=payload.division_id,
        target_role=payload.target_role.value,
        token_hash=hash_opaque_token(raw_token),
        created_by=ctx.user.id,
        expires_at=now + timedelta(hours=payload.expires_in_hours),
    )
    db.add(inv)
    await db.flush()

    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="invitation.create",
        resource_type="invitation",
        resource_id=inv.id,
        summary={
            "target_role": inv.target_role,
            "division_id": str(inv.division_id) if inv.division_id else None,
        },
    )
    await db.commit()
    await db.refresh(inv)
    return InvitationCreatedOut(
        id=inv.id,
        project_id=inv.project_id,
        division_id=inv.division_id,
        target_role=ProjectRole(inv.target_role),
        expires_at=inv.expires_at,
        used_at=inv.used_at,
        revoked_at=inv.revoked_at,
        created_at=inv.created_at,
        token=raw_token,
    )


async def list_invitations(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
) -> list[Invitation]:
    stmt = select(Invitation).where(Invitation.project_id == ctx.project.id)
    if ctx.role == ProjectRole.DIVISION_COORDINATOR:
        stmt = stmt.where(Invitation.division_id == ctx.division_id)
    stmt = stmt.order_by(Invitation.created_at.desc())
    return list((await db.scalars(stmt)).all())


async def revoke_invitation(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    invitation_id: uuid.UUID,
) -> None:
    inv = await db.scalar(
        select(Invitation).where(
            Invitation.id == invitation_id,
            Invitation.project_id == ctx.project.id,
        )
    )
    if inv is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Undangan tidak ditemukan.",
            status_code=404,
        )
    if ctx.role == ProjectRole.DIVISION_COORDINATOR and inv.division_id != ctx.division_id:
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda hanya dapat mencabut undangan untuk divisi Anda.",
            status_code=403,
        )
    if inv.used_at is not None:
        raise AppError(
            code=ErrorCode.INVITATION_ALREADY_USED,
            message="Undangan sudah digunakan dan tidak dapat dicabut.",
            status_code=409,
        )
    inv.revoked_at = datetime.now(UTC)
    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="invitation.revoke",
        resource_type="invitation",
        resource_id=inv.id,
    )
    await db.commit()


async def accept_invitation(
    db: AsyncSession,
    *,
    raw_token: str,
    user_id: uuid.UUID,
) -> ProjectMember:
    """Atomic one-time invitation acceptance preventing race-condition double use."""
    token_hash = hash_opaque_token(raw_token)
    inv = await db.scalar(select(Invitation).where(Invitation.token_hash == token_hash))
    if inv is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Token undangan tidak valid.",
            status_code=404,
        )

    now = datetime.now(UTC)
    if inv.revoked_at is not None:
        raise AppError(
            code=ErrorCode.INVITATION_EXPIRED,
            message="Undangan telah dicabut.",
            status_code=409,
        )
    if inv.used_at is not None:
        raise AppError(
            code=ErrorCode.INVITATION_ALREADY_USED,
            message="Undangan sudah pernah digunakan.",
            status_code=409,
        )
    if _as_utc(inv.expires_at) <= now:
        raise AppError(
            code=ErrorCode.INVITATION_EXPIRED,
            message="Undangan telah kedaluwarsa.",
            status_code=409,
        )

    project = await db.get(Project, inv.project_id)
    if project is None or project.status != "active":
        raise AppError(
            code=ErrorCode.INVALID_STATE_TRANSITION,
            message="Proyek tidak aktif.",
            status_code=409,
        )

    existing_member = await db.scalar(
        select(ProjectMember).where(
            ProjectMember.project_id == inv.project_id,
            ProjectMember.user_id == user_id,
            ProjectMember.status == "active",
        )
    )
    if existing_member is not None:
        raise AppError(
            code=ErrorCode.INVALID_STATE_TRANSITION,
            message="Anda sudah menjadi anggota aktif proyek ini.",
            status_code=409,
        )

    # Atomic conditional update: guarantees at most ONE concurrent request consumes the token
    consume_res = await db.execute(
        update(Invitation)
        .where(
            Invitation.id == inv.id,
            Invitation.used_at.is_(None),
            Invitation.revoked_at.is_(None),
            Invitation.expires_at > now,
        )
        .values(used_at=now, used_by=user_id)
        .execution_options(synchronize_session=False)
    )
    if getattr(consume_res, "rowcount", 0) != 1:
        await db.rollback()
        raise AppError(
            code=ErrorCode.INVITATION_ALREADY_USED,
            message="Undangan sudah digunakan atau tidak lagi berlaku.",
            status_code=409,
        )

    # Reactivate removed membership if user previously belonged to this project, else create new
    prior_member = await db.scalar(
        select(ProjectMember).where(
            ProjectMember.project_id == inv.project_id,
            ProjectMember.user_id == user_id,
        )
    )
    if prior_member is not None:
        prior_member.role = inv.target_role
        prior_member.division_id = inv.division_id
        prior_member.status = "active"
        member = prior_member
    else:
        member = ProjectMember(
            project_id=inv.project_id,
            user_id=user_id,
            role=inv.target_role,
            division_id=inv.division_id,
            status="active",
        )
        db.add(member)

    await db.flush()
    record_audit(
        db,
        actor_user_id=user_id,
        project_id=inv.project_id,
        action="invitation.accept",
        resource_type="project_member",
        resource_id=member.id,
        summary={"invitation_id": str(inv.id), "role": member.role},
    )
    await db.commit()
    await db.refresh(member)
    return member
