import uuid
from datetime import UTC, datetime

from fastapi import APIRouter, Depends, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext, get_project_context
from app.core.errors import AppError, ErrorCode
from app.core.permissions import ModuleKey, ProjectRole
from app.core.schemas import ok
from app.db.session import get_db
from app.modules.pubdok.models import PubdokRequest, PublicationLink, ShotListItem
from app.modules.rundown.models import RundownSession

router = APIRouter(prefix="/projects/{project_id}/pubdok", tags=["Pubdok"])


def _can_manage_pubdok(ctx: ProjectContext) -> bool:
    return ctx.role == ProjectRole.PROJECT_LEADER or ModuleKey.PUBDOK in ctx.enabled_modules


class CreatePubdokRequest(BaseModel):
    asset_type: str = Field(min_length=2, max_length=64)
    title: str = Field(min_length=2, max_length=200)
    description: str | None = None
    due_at: datetime | None = None


class UpdatePubdokRequest(BaseModel):
    status: str | None = Field(default=None, pattern="^(queued|in_progress|needs_revision|done)$")
    result_url: str | None = Field(default=None, max_length=512)


class CreateShotItemRequest(BaseModel):
    moment_title: str = Field(min_length=2, max_length=200)
    shot_type: str = Field(default="photo", pattern="^(photo|video)$")
    rundown_session_id: uuid.UUID | None = None


class CaptureShotRequest(BaseModel):
    is_captured: bool


class CreatePublicationLinkRequest(BaseModel):
    title: str = Field(min_length=2, max_length=200)
    platform: str = Field(min_length=2, max_length=64)
    scheduled_at: datetime | None = None
    post_url: str | None = Field(default=None, max_length=512)
    drive_folder_url: str | None = Field(default=None, max_length=512)
    status: str = Field(default="planned", pattern="^(planned|published)$")


@router.get("/requests")
async def list_requests(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    rows = (
        await db.scalars(
            select(PubdokRequest)
            .where(PubdokRequest.project_id == ctx.project.id)
            .order_by(PubdokRequest.created_at.desc())
        )
    ).all()
    return ok(
        [
            {
                "id": str(r.id),
                "asset_type": r.asset_type,
                "title": r.title,
                "description": r.description,
                "status": r.status,
                "result_url": r.result_url,
                "due_at": r.due_at.isoformat() if r.due_at else None,
            }
            for r in rows
        ]
    )


@router.post("/requests", status_code=status.HTTP_201_CREATED)
async def create_request(
    body: CreatePubdokRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    req = PubdokRequest(
        project_id=ctx.project.id,
        requester_user_id=ctx.user.id,
        requester_division_id=ctx.division_id,
        asset_type=body.asset_type.strip(),
        title=body.title.strip(),
        description=body.description,
        due_at=body.due_at,
    )
    db.add(req)
    await db.commit()
    await db.refresh(req)
    return ok({"id": str(req.id), "title": req.title, "status": req.status})


@router.patch("/requests/{request_id}")
async def update_request(
    request_id: uuid.UUID,
    body: UpdatePubdokRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    if not _can_manage_pubdok(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Hanya Pubdok atau Ketua yang dapat memperbarui antrean desain.",
            status_code=403,
        )
    req = await db.scalar(
        select(PubdokRequest).where(
            PubdokRequest.id == request_id,
            PubdokRequest.project_id == ctx.project.id,
        )
    )
    if req is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Request desain tidak ditemukan.",
            status_code=404,
        )
    if body.status is not None:
        req.status = body.status
    if "result_url" in body.model_fields_set:
        req.result_url = body.result_url
    await db.commit()
    return ok({"id": str(req.id), "status": req.status, "result_url": req.result_url})


@router.get("/shot-list")
async def list_shot_list(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    rows = (
        await db.scalars(
            select(ShotListItem)
            .where(ShotListItem.project_id == ctx.project.id)
            .order_by(ShotListItem.created_at.asc())
        )
    ).all()
    return ok(
        [
            {
                "id": str(s.id),
                "rundown_session_id": str(s.rundown_session_id) if s.rundown_session_id else None,
                "moment_title": s.moment_title,
                "shot_type": s.shot_type,
                "is_captured": s.is_captured,
            }
            for s in rows
        ]
    )


@router.post("/shot-list", status_code=status.HTTP_201_CREATED)
async def create_shot_item(
    body: CreateShotItemRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    item = ShotListItem(
        project_id=ctx.project.id,
        rundown_session_id=body.rundown_session_id,
        moment_title=body.moment_title.strip(),
        shot_type=body.shot_type,
        is_captured=False,
    )
    db.add(item)
    await db.commit()
    await db.refresh(item)
    return ok(
        {
            "id": str(item.id),
            "rundown_session_id": str(item.rundown_session_id) if item.rundown_session_id else None,
            "moment_title": item.moment_title,
            "shot_type": item.shot_type,
            "is_captured": item.is_captured,
        }
    )


@router.post("/shot-list/generate-from-rundown")
async def generate_shot_list_from_rundown(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    """Idempotently derive Live Shot-List items from Rundown Sessions (FR-11)."""
    if not _can_manage_pubdok(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Hanya Pubdok atau Ketua yang dapat menurunkan shot-list dari rundown.",
            status_code=403,
        )
    sessions = (
        await db.scalars(
            select(RundownSession)
            .where(RundownSession.project_id == ctx.project.id)
            .order_by(RundownSession.planned_start_at.asc())
        )
    ).all()
    existing_session_ids = set(
        (
            await db.scalars(
                select(ShotListItem.rundown_session_id).where(
                    ShotListItem.project_id == ctx.project.id,
                    ShotListItem.rundown_session_id.is_not(None),
                )
            )
        ).all()
    )
    created = 0
    for s in sessions:
        if s.id not in existing_session_ids:
            db.add(
                ShotListItem(
                    project_id=ctx.project.id,
                    rundown_session_id=s.id,
                    moment_title=f"Dokumentasi: {s.title}",
                    shot_type="photo",
                )
            )
            created += 1
    await db.commit()
    return ok({"created_shots": created})


@router.patch("/shot-list/{item_id}")
async def toggle_shot_captured(
    item_id: uuid.UUID,
    body: CaptureShotRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    item = await db.scalar(
        select(ShotListItem).where(
            ShotListItem.id == item_id,
            ShotListItem.project_id == ctx.project.id,
        )
    )
    if item is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Item shot-list tidak ditemukan.",
            status_code=404,
        )
    item.is_captured = body.is_captured
    item.captured_by = ctx.user.id if body.is_captured else None
    item.captured_at = datetime.now(UTC) if body.is_captured else None
    await db.commit()
    return ok({"id": str(item.id), "is_captured": item.is_captured})


@router.get("/publications")
async def list_publications(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    rows = (
        await db.scalars(
            select(PublicationLink)
            .where(PublicationLink.project_id == ctx.project.id)
            .order_by(PublicationLink.created_at.desc())
        )
    ).all()
    return ok(
        [
            {
                "id": str(p.id),
                "title": p.title,
                "platform": p.platform,
                "scheduled_at": p.scheduled_at.isoformat() if p.scheduled_at else None,
                "post_url": p.post_url,
                "drive_folder_url": p.drive_folder_url,
                "status": p.status,
            }
            for p in rows
        ]
    )


@router.post("/publications", status_code=status.HTTP_201_CREATED)
async def create_publication(
    body: CreatePublicationLinkRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    if not _can_manage_pubdok(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Hanya Pubdok atau Ketua yang dapat mengelola kalender publikasi.",
            status_code=403,
        )
    row = PublicationLink(
        project_id=ctx.project.id,
        title=body.title.strip(),
        platform=body.platform.strip(),
        scheduled_at=body.scheduled_at,
        post_url=body.post_url,
        drive_folder_url=body.drive_folder_url,
        status=body.status,
        created_by=ctx.user.id,
    )
    db.add(row)
    await db.commit()
    await db.refresh(row)
    return ok({"id": str(row.id), "title": row.title, "platform": row.platform})


class UpdatePublicationLinkRequest(BaseModel):
    post_url: str | None = Field(default=None, max_length=512)
    status: str | None = Field(default=None, pattern="^(planned|published)$")


@router.patch("/publications/{pub_id}")
async def update_publication(
    pub_id: uuid.UUID,
    body: UpdatePublicationLinkRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    if not _can_manage_pubdok(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Hanya Pubdok atau Ketua yang dapat memperbarui publikasi.",
            status_code=403,
        )
    row = await db.scalar(
        select(PublicationLink).where(
            PublicationLink.id == pub_id,
            PublicationLink.project_id == ctx.project.id,
        )
    )
    if row is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Jadwal publikasi tidak ditemukan.",
            status_code=404,
        )
    if body.post_url is not None:
        row.post_url = body.post_url.strip()
        row.status = "published"
    if body.status is not None:
        row.status = body.status
    await db.commit()
    return ok({"id": str(row.id), "post_url": row.post_url, "status": row.status})
