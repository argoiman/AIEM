import uuid

from fastapi import APIRouter, Depends, File, Header, Query, Response, UploadFile, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext, get_project_context, require_permission
from app.core.permissions import Permission
from app.core.schemas import ok
from app.db.session import get_db
from app.modules.finance import service
from app.modules.finance.schemas import (
    CommitImportRequest,
    CreateBudgetItemRequest,
    CreateBudgetRequest,
    CreateTransactionRequest,
    RejectReimbursementRequest,
    SubmitReimbursementRequest,
)

router = APIRouter(prefix="/projects/{project_id}", tags=["Finance & RAB"])


@router.get("/budgets")
async def list_budgets(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    items = await service.list_budgets(db, ctx=ctx)
    return ok([b.model_dump(mode="json") for b in items])


@router.post("/budgets", status_code=status.HTTP_201_CREATED)
async def create_budget(
    body: CreateBudgetRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    b = await service.create_budget(db, ctx=ctx, payload=body)
    return ok(b.model_dump(mode="json"))


@router.post("/budgets/{budget_id}/items", status_code=status.HTTP_201_CREATED)
async def add_budget_item(
    budget_id: uuid.UUID,
    body: CreateBudgetItemRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    b = await service.add_budget_item(db, ctx=ctx, budget_id=budget_id, payload=body)
    return ok(b.model_dump(mode="json"))


@router.post("/budgets/{budget_id}/approve")
async def approve_budget(
    budget_id: uuid.UUID,
    ctx: ProjectContext = Depends(require_permission(Permission.FINANCE_APPROVE)),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    b = await service.approve_budget(db, ctx=ctx, budget_id=budget_id)
    return ok(b.model_dump(mode="json"))


@router.get("/transactions")
async def list_transactions(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    summary = await service.list_transactions_and_summary(db, ctx=ctx)
    return ok(summary)


@router.post("/transactions", status_code=status.HTTP_201_CREATED)
async def create_transaction(
    body: CreateTransactionRequest,
    idempotency_key: str | None = Header(default=None, alias="Idempotency-Key"),
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    tx = await service.record_transaction(
        db, ctx=ctx, payload=body, idempotency_key=idempotency_key
    )
    return ok(tx.model_dump(mode="json"))


@router.get("/reimbursements")
async def list_reimbursements(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    items = await service.list_reimbursements(db, ctx=ctx)
    return ok([r.model_dump(mode="json") for r in items])


@router.post("/reimbursements", status_code=status.HTTP_201_CREATED)
async def submit_reimbursement(
    body: SubmitReimbursementRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    reimb = await service.submit_reimbursement(db, ctx=ctx, payload=body)
    return ok(reimb.model_dump(mode="json"))


@router.post("/reimbursements/{reimbursement_id}/review")
async def coordinator_review(
    reimbursement_id: uuid.UUID,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    reimb = await service.coordinator_review_reimbursement(
        db, ctx=ctx, reimbursement_id=reimbursement_id
    )
    return ok(reimb.model_dump(mode="json"))


@router.post("/reimbursements/{reimbursement_id}/verify")
async def treasurer_verify(
    reimbursement_id: uuid.UUID,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    reimb, tx = await service.treasurer_verify_reimbursement(
        db, ctx=ctx, reimbursement_id=reimbursement_id
    )
    return ok(
        {
            "reimbursement": reimb.model_dump(mode="json"),
            "transaction": tx.model_dump(mode="json"),
        }
    )


@router.post("/reimbursements/{reimbursement_id}/reject")
async def reject_reimbursement(
    reimbursement_id: uuid.UUID,
    body: RejectReimbursementRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    reimb = await service.reject_reimbursement(
        db, ctx=ctx, reimbursement_id=reimbursement_id, reason=body.rejection_reason
    )
    return ok(reimb.model_dump(mode="json"))


@router.post("/finance/import-preview")
async def import_preview(
    budget_id: uuid.UUID = Query(...),
    file: UploadFile = File(...),
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    raw = await file.read()
    preview = await service.preview_spreadsheet_import(
        db,
        ctx=ctx,
        budget_id=budget_id,
        filename=file.filename or "upload.csv",
        raw_bytes=raw,
    )
    return ok(preview)


@router.post("/finance/import-commit")
async def import_commit(
    body: CommitImportRequest,
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    res = await service.commit_spreadsheet_import(db, ctx=ctx, batch_id=body.batch_id)
    return ok(res)


@router.get("/finance/export")
async def export_xlsx(
    ctx: ProjectContext = Depends(get_project_context),
    db: AsyncSession = Depends(get_db),
) -> Response:
    xlsx_bytes = await service.export_finance_xlsx(db, ctx=ctx)
    return Response(
        content=xlsx_bytes,
        media_type="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
        headers={"Content-Disposition": 'attachment; filename="aiem_finance_export.xlsx"'},
    )
