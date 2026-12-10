import secrets
import uuid
from datetime import UTC, datetime

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext
from app.core.errors import AppError, ErrorCode
from app.core.permissions import ModuleKey, ProjectRole
from app.modules.audit.service import record_audit
from app.modules.documents.models import DocumentRequest, DocumentVersion, ProjectDocument
from app.modules.documents.schemas import (
    CreateDocumentRequestPayload,
    UpdateDocumentRequestPayload,
)


def _can_process_letters(ctx: ProjectContext) -> bool:
    return (
        ctx.role == ProjectRole.PROJECT_LEADER
        or ModuleKey.DOCUMENTS_LETTERS in ctx.enabled_modules
    )


async def list_document_requests(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
) -> list[DocumentRequest]:
    stmt = select(DocumentRequest).where(DocumentRequest.project_id == ctx.project.id)
    if not _can_process_letters(ctx):
        stmt = stmt.where(DocumentRequest.requester_user_id == ctx.user.id)
    stmt = stmt.order_by(DocumentRequest.created_at.desc())
    return list((await db.scalars(stmt)).all())


async def create_document_request(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    payload: CreateDocumentRequestPayload,
) -> DocumentRequest:
    req = DocumentRequest(
        project_id=ctx.project.id,
        requester_user_id=ctx.user.id,
        requester_division_id=ctx.division_id,
        letter_type=payload.letter_type.strip(),
        title=payload.title.strip(),
        notes=payload.notes,
        status="queued",
    )
    db.add(req)
    await db.flush()
    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="document_request.create",
        resource_type="document_request",
        resource_id=req.id,
    )
    await db.commit()
    await db.refresh(req)
    return req


async def update_document_request(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    request_id: uuid.UUID,
    payload: UpdateDocumentRequestPayload,
) -> DocumentRequest:
    req = await db.scalar(
        select(DocumentRequest).where(
            DocumentRequest.id == request_id,
            DocumentRequest.project_id == ctx.project.id,
        )
    )
    if req is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Permintaan surat tidak ditemukan.",
            status_code=404,
        )
    if not _can_process_letters(ctx) and req.requester_user_id != ctx.user.id:
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak memiliki izin mengubah permintaan surat ini.",
            status_code=403,
        )
    if req.status == "approved":
        raise AppError(
            code=ErrorCode.INVALID_STATE_TRANSITION,
            message="Surat yang sudah disetujui tidak dapat diubah.",
            status_code=409,
        )
    if payload.title is not None:
        req.title = payload.title.strip()
    if "notes" in payload.model_fields_set:
        req.notes = payload.notes
    if payload.draft_file_ref is not None:
        req.draft_file_ref = payload.draft_file_ref
        if req.status == "queued":
            req.status = "drafting"
    req.version += 1
    await db.commit()
    await db.refresh(req)
    return req


async def submit_document_request(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    request_id: uuid.UUID,
) -> DocumentRequest:
    if not _can_process_letters(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Hanya Sekretaris atau Ketua yang dapat mengajukan draf untuk persetujuan.",
            status_code=403,
        )
    req = await db.scalar(
        select(DocumentRequest).where(
            DocumentRequest.id == request_id,
            DocumentRequest.project_id == ctx.project.id,
        )
    )
    if req is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Permintaan surat tidak ditemukan.",
            status_code=404,
        )
    if req.status not in {"queued", "drafting", "revision_requested"}:
        raise AppError(
            code=ErrorCode.INVALID_STATE_TRANSITION,
            message="Status permintaan surat tidak valid untuk diajukan.",
            status_code=409,
        )
    req.status = "submitted"
    req.version += 1
    await db.commit()
    await db.refresh(req)
    return req


async def approve_document_request(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    request_id: uuid.UUID,
) -> tuple[DocumentRequest, ProjectDocument]:
    """Ketua approves letter -> generates internal validation stamp (not certified e-sign)."""
    req = await db.scalar(
        select(DocumentRequest).where(
            DocumentRequest.id == request_id,
            DocumentRequest.project_id == ctx.project.id,
        )
    )
    if req is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Permintaan surat tidak ditemukan.",
            status_code=404,
        )
    if req.status != "submitted":
        raise AppError(
            code=ErrorCode.INVALID_STATE_TRANSITION,
            message="Hanya surat berstatus submitted yang dapat disetujui.",
            status_code=409,
        )

    now = datetime.now(UTC)
    stamp_code = f"AIEM-INT-{secrets.token_hex(4).upper()}"
    req.status = "approved"
    req.approved_by = ctx.user.id
    req.approved_at = now
    req.internal_stamp_code = stamp_code
    req.version += 1

    file_key = req.draft_file_ref or f"internal-letter/{req.id}.pdf"
    doc = ProjectDocument(
        project_id=ctx.project.id,
        division_id=req.requester_division_id,
        category=req.letter_type,
        title=req.title,
        visibility="all_committee",
        file_key=file_key,
        uploaded_by=ctx.user.id,
        current_version=1,
        internal_stamp_code=stamp_code,
    )
    db.add(doc)
    await db.flush()
    db.add(
        DocumentVersion(
            project_id=ctx.project.id,
            document_id=doc.id,
            version_number=1,
            file_key=file_key,
            uploaded_by=ctx.user.id,
            notes=f"Approved internally with stamp {stamp_code}",
        )
    )

    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="document_request.approve",
        resource_type="document_request",
        resource_id=req.id,
        summary={"internal_stamp_code": stamp_code, "document_id": str(doc.id)},
    )
    await db.commit()
    await db.refresh(req)
    await db.refresh(doc)
    return req, doc


async def reject_document_request(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    request_id: uuid.UUID,
    revision_notes: str,
) -> DocumentRequest:
    req = await db.scalar(
        select(DocumentRequest).where(
            DocumentRequest.id == request_id,
            DocumentRequest.project_id == ctx.project.id,
        )
    )
    if req is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Permintaan surat tidak ditemukan.",
            status_code=404,
        )
    if req.status != "submitted":
        raise AppError(
            code=ErrorCode.INVALID_STATE_TRANSITION,
            message="Hanya surat berstatus submitted yang dapat dikembalikan/ditolak.",
            status_code=409,
        )
    req.status = "revision_requested"
    req.revision_notes = revision_notes.strip()
    req.version += 1
    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="document_request.reject",
        resource_type="document_request",
        resource_id=req.id,
    )
    await db.commit()
    await db.refresh(req)
    return req


async def list_project_documents(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
) -> list[ProjectDocument]:
    docs = (
        await db.scalars(
            select(ProjectDocument)
            .where(ProjectDocument.project_id == ctx.project.id)
            .order_by(ProjectDocument.created_at.desc())
        )
    ).all()

    if ctx.role == ProjectRole.PROJECT_LEADER:
        return list(docs)

    visible_docs: list[ProjectDocument] = []

    for doc in docs:
        visibility = doc.visibility

        if visibility == "all_committee":
            visible_docs.append(doc)
            continue

        if visibility == "division_only":
            if doc.division_id is not None and doc.division_id == ctx.division_id:
                visible_docs.append(doc)
            continue

        if visibility == "coordinator_up":
            if ctx.role in {
                ProjectRole.FIELD_COORDINATOR,
                ProjectRole.DIVISION_COORDINATOR,
            }:
                visible_docs.append(doc)
            continue

        if visibility == "restricted":
            if ctx.role == ProjectRole.FIELD_COORDINATOR:
                visible_docs.append(doc)
            continue

    return visible_docs