
import uuid

from fastapi import APIRouter, Depends, Response, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import (
    AuthenticatedPrincipal,
    ProjectContext,
    get_current_principal,
    require_permission,
)
from app.core.permissions import Permission
from app.core.schemas import ok
from app.db.session import get_db
from app.modules.invitations import service
from app.modules.invitations.schemas import (
    AcceptInvitationRequest,
    CreateInvitationRequest,
    InvitationOut,
    InvitationPreviewOut,
)

project_router = APIRouter(
    prefix="/projects/{project_id}/invitations",
    tags=["Invitations"],
)
public_router = APIRouter(
    prefix="/invitations",
    tags=["Invitations"],
)


@project_router.post("", status_code=status.HTTP_201_CREATED)
async def create_invitation(
    body: CreateInvitationRequest,
    ctx: ProjectContext = Depends(
        require_permission(Permission.INVITATION_READ)
    ),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    created = await service.create_invitation(
        db,
        ctx=ctx,
        payload=body,
    )
    return ok(created.model_dump(mode="json"))


@project_router.get("")
async def list_invitations(
    ctx: ProjectContext = Depends(
        require_permission(Permission.INVITATION_READ)
    ),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    items = await service.list_invitations(db, ctx=ctx)
    return ok(
        [
            InvitationOut.model_validate(item).model_dump(mode="json")
            for item in items
        ]
    )


@project_router.post(
    "/{invitation_id}/revoke",
    status_code=status.HTTP_204_NO_CONTENT,
)
async def revoke_invitation(
    invitation_id: uuid.UUID,
    ctx: ProjectContext = Depends(
        require_permission(Permission.INVITATION_READ)
    ),
    db: AsyncSession = Depends(get_db),
) -> Response:
    await service.revoke_invitation(
        db,
        ctx=ctx,
        invitation_id=invitation_id,
    )
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@public_router.get("/{token}/preview")
async def preview_invitation(
    token: str,
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    preview = await service.preview_invitation(
        db,
        raw_token=token,
    )
    return ok(
        InvitationPreviewOut(**preview).model_dump(mode="json")
    )


@public_router.post(
    "/accept",
    status_code=status.HTTP_201_CREATED,
)
async def accept_invitation(
    body: AcceptInvitationRequest,
    principal: AuthenticatedPrincipal = Depends(get_current_principal),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    member = await service.accept_invitation(
        db,
        raw_token=body.token,
        user_id=principal.user.id,
    )
    return ok(
        {
            "membership_id": str(member.id),
            "project_id": str(member.project_id),
            "role": member.role,
            "division_id": (
                str(member.division_id)
                if member.division_id
                else None
            ),
        }
    )
