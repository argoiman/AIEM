import uuid
from pathlib import Path

from fastapi import APIRouter, Depends, File, Query, Response, UploadFile, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext, get_project_context
from app.core.errors import AppError, ErrorCode
from app.core.schemas import ok
from app.db.session import get_db
from app.integrations.storage.local_private import LocalPrivateStorage
from app.modules.files.models import FileObject

router = APIRouter(prefix="/projects/{project_id}/files", tags=["Private Files"])


@router.post("/upload", status_code=status.HTTP_201_CREATED)
async def upload_file(
    category: str = Query(default="general", max_length=64),
    visibility: str = Query(default="all_committee", pattern="^(all_committee|division_only)$"),
    file: UploadFile = File(...),
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    raw = await file.read()
    safe_name = Path(file.filename or "upload.bin").name[:255]
    storage = LocalPrivateStorage()
    object_key, mime_type = storage.save(project_id=ctx.project.id, filename=safe_name, content=raw)

    obj = FileObject(
        project_id=ctx.project.id,
        uploaded_by=ctx.user.id,
        category=category,
        visibility=visibility,
        original_filename=safe_name,
        object_key=object_key,
        mime_type=mime_type,
        size_bytes=len(raw),
    )
    db.add(obj)
    await db.commit()
    await db.refresh(obj)
    return ok(
        {
            "id": str(obj.id),
            "original_filename": obj.original_filename,
            "mime_type": obj.mime_type,
            "size_bytes": obj.size_bytes,
            "category": obj.category,
        }
    )


@router.get("/{file_id}/download")
async def download_file(
    file_id: uuid.UUID,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> Response:
    obj = await db.scalar(
        select(FileObject).where(
            FileObject.id == file_id,
            FileObject.project_id == ctx.project.id,
        )
    )
    if obj is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Berkas tidak ditemukan.",
            status_code=404,
        )
    storage = LocalPrivateStorage()
    data = storage.read(obj.object_key)
    return Response(
        content=data,
        media_type=obj.mime_type,
        headers={
            "Content-Disposition": f'attachment; filename="{obj.original_filename}"',
            "Cache-Control": "private, no-store",
        },
    )
