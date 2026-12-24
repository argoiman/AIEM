import mimetypes
import uuid
from pathlib import Path

from fastapi import APIRouter, Depends, File, Form, Response, UploadFile, status
from pydantic import BaseModel, Field
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext, get_project_context, require_permission
from app.core.errors import AppError, ErrorCode
from app.core.permissions import Permission, ProjectRole
from app.core.schemas import ok
from app.db.session import get_db
from app.integrations.storage.local_private import LocalPrivateStorage
from app.modules.documents import service
from app.modules.documents.models import ProjectDocument
from app.modules.documents.schemas import (
    CreateDocumentRequestPayload,
    DocumentRequestOut,
    ProjectDocumentOut,
    RejectDocumentRequestPayload,
    UpdateDocumentRequestPayload,
)

router = APIRouter(prefix="/projects/{project_id}", tags=["Documents & Letters"])


class CreateProjectDocumentPayload(BaseModel):
    title: str = Field(min_length=2, max_length=200)
    category: str = Field(default="other", max_length=64)
    visibility: str = Field(default="all_committee", max_length=32)
    file_key: str = Field(default="uploaded/document.pdf", max_length=512)


@router.get("/document-requests")
async def list_document_requests(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    items = await service.list_document_requests(db, ctx=ctx)
    return ok([DocumentRequestOut.model_validate(i).model_dump(mode="json") for i in items])


@router.post("/document-requests", status_code=status.HTTP_201_CREATED)
async def create_document_request(
    body: CreateDocumentRequestPayload,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    req = await service.create_document_request(db, ctx=ctx, payload=body)
    return ok(DocumentRequestOut.model_validate(req).model_dump(mode="json"))


@router.patch("/document-requests/{request_id}")
async def update_document_request(
    request_id: uuid.UUID,
    body: UpdateDocumentRequestPayload,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    req = await service.update_document_request(
        db, ctx=ctx, request_id=request_id, payload=body
    )
    return ok(DocumentRequestOut.model_validate(req).model_dump(mode="json"))


@router.post("/document-requests/{request_id}/submit")
async def submit_document_request(
    request_id: uuid.UUID,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    req = await service.submit_document_request(db, ctx=ctx, request_id=request_id)
    return ok(DocumentRequestOut.model_validate(req).model_dump(mode="json"))


@router.post("/document-requests/{request_id}/approve")
async def approve_document_request(
    request_id: uuid.UUID,
    ctx: ProjectContext = Depends(require_permission(Permission.DOCUMENT_APPROVE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    req, doc = await service.approve_document_request(db, ctx=ctx, request_id=request_id)
    return ok(
        {
            "request": DocumentRequestOut.model_validate(req).model_dump(mode="json"),
            "document": ProjectDocumentOut.model_validate(doc).model_dump(mode="json"),
        }
    )


@router.post("/document-requests/{request_id}/reject")
async def reject_document_request(
    request_id: uuid.UUID,
    body: RejectDocumentRequestPayload,
    ctx: ProjectContext = Depends(require_permission(Permission.DOCUMENT_APPROVE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    req = await service.reject_document_request(
        db, ctx=ctx, request_id=request_id, revision_notes=body.revision_notes
    )
    return ok(DocumentRequestOut.model_validate(req).model_dump(mode="json"))


@router.get("/documents")
async def list_documents(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    docs = await service.list_project_documents(db, ctx=ctx)
    return ok([ProjectDocumentOut.model_validate(d).model_dump(mode="json") for d in docs])


@router.post("/documents", status_code=status.HTTP_201_CREATED)
async def create_document(
    body: CreateProjectDocumentPayload,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    vis_map = {
        "coordinators": "coordinator_up",
        "division_internal": "division_only",
    }
    normalized_vis = vis_map.get(body.visibility.strip(), body.visibility.strip())
    doc = ProjectDocument(
        project_id=ctx.project.id,
        division_id=ctx.division_id,
        category=body.category.strip(),
        title=body.title.strip(),
        visibility=normalized_vis,
        file_key=body.file_key.strip(),
        uploaded_by=ctx.user.id,
    )
    db.add(doc)
    await db.commit()
    await db.refresh(doc)
    return ok(ProjectDocumentOut.model_validate(doc).model_dump(mode="json"))


@router.post("/documents/upload", status_code=status.HTTP_201_CREATED)
async def upload_document(
    file: UploadFile = File(...),
    title: str = Form(min_length=2, max_length=200),
    category: str = Form(default="other", max_length=64),
    visibility: str = Form(default="all_committee", max_length=32),
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    """Upload berkas fisik (PDF, DOCX, XLSX, PNG, JPG, SVG, CSV) ke Brankas Dokumen."""
    raw = await file.read()
    storage = LocalPrivateStorage()
    object_key, _mime = storage.save(
        project_id=ctx.project.id,
        filename=file.filename or "document.pdf",
        content=raw,
    )
    vis_map = {
        "coordinators": "coordinator_up",
        "division_internal": "division_only",
    }
    normalized_vis = vis_map.get(visibility.strip(), visibility.strip())
    doc = ProjectDocument(
        project_id=ctx.project.id,
        division_id=ctx.division_id,
        category=category.strip(),
        title=title.strip(),
        visibility=normalized_vis,
        file_key=object_key,
        uploaded_by=ctx.user.id,
    )
    db.add(doc)
    await db.commit()
    await db.refresh(doc)
    return ok(ProjectDocumentOut.model_validate(doc).model_dump(mode="json"))


@router.get("/documents/{doc_id}/download")
async def download_document(
    doc_id: uuid.UUID,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> Response:
    """Unduh berkas fisik dari Brankas Dokumen dengan pemeriksaan RBAC & visibilitas."""
    doc = await db.scalar(
        select(ProjectDocument).where(
            ProjectDocument.id == doc_id,
            ProjectDocument.project_id == ctx.project.id,
        )
    )
    if doc is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Dokumen tidak ditemukan.",
            status_code=404,
        )

    vis = doc.visibility
    allowed = False
    if ctx.role == ProjectRole.PROJECT_LEADER or vis == "all_committee":
        allowed = True
    elif vis in {"coordinator_up", "coordinators"}:
        allowed = ctx.role in {
            ProjectRole.FIELD_COORDINATOR,
            ProjectRole.DIVISION_COORDINATOR,
        }
    elif vis in {"division_only", "division_internal"}:
        allowed = ctx.division_id is not None and ctx.division_id == doc.division_id
    elif vis == "restricted":
        allowed = Permission.INCIDENT_READ_RESTRICTED in ctx.permissions

    if not allowed:
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak memiliki akses untuk mengunduh dokumen ini.",
            status_code=403,
        )

    storage = LocalPrivateStorage()
    raw = storage.read(doc.file_key)
    ext = Path(doc.file_key).suffix.lower()
    mime, _ = mimetypes.guess_type(doc.file_key)
    safe_name = doc.title.replace('"', "")
    if ext and not safe_name.lower().endswith(ext):
        safe_name = f"{safe_name}{ext}"
    return Response(
        content=raw,
        media_type=mime or "application/octet-stream",
        headers={
            "Content-Disposition": f'attachment; filename="{safe_name}"',
            "Cache-Control": "private, no-store",
        },
    )
