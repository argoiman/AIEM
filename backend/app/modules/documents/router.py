import uuid

from fastapi import APIRouter, Depends, status
from pydantic import BaseModel, Field
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext, get_project_context, require_permission
from app.core.permissions import Permission
from app.core.schemas import ok
from app.db.session import get_db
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
    doc = ProjectDocument(
        project_id=ctx.project.id,
        division_id=ctx.division_id,
        category=body.category.strip(),
        title=body.title.strip(),
        visibility=body.visibility.strip(),
        file_key=body.file_key.strip(),
        uploaded_by=ctx.user.id,
    )
    db.add(doc)
    await db.commit()
    await db.refresh(doc)
    return ok(ProjectDocumentOut.model_validate(doc).model_dump(mode="json"))
