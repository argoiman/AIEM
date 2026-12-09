import csv
import io
import uuid
from datetime import UTC, datetime
from decimal import Decimal, InvalidOperation

from openpyxl import Workbook, load_workbook
from sqlalchemy import select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import ProjectContext
from app.core.errors import AppError, ErrorCode
from app.core.permissions import ModuleKey, ProjectRole
from app.modules.audit.service import record_audit
from app.modules.finance.models import (
    Budget,
    BudgetItem,
    FinanceImportBatch,
    FinanceTransaction,
    Reimbursement,
)
from app.modules.finance.schemas import (
    BudgetItemOut,
    BudgetOut,
    CreateBudgetItemRequest,
    CreateBudgetRequest,
    CreateTransactionRequest,
    ReimbursementOut,
    SubmitReimbursementRequest,
    TransactionOut,
)


def _is_treasurer(ctx: ProjectContext) -> bool:
    return ModuleKey.FINANCE_RAB in ctx.enabled_modules


def _can_manage_finance(ctx: ProjectContext) -> bool:
    return ctx.role == ProjectRole.PROJECT_LEADER or _is_treasurer(ctx)


def _can_read_finance(ctx: ProjectContext) -> bool:
    return ctx.role in {ProjectRole.PROJECT_LEADER, ProjectRole.FIELD_COORDINATOR} or _is_treasurer(
        ctx
    )


def _fmt(val: Decimal) -> str:
    return f"{val.quantize(Decimal('0.01')):.2f}"


def _tx_to_out(tx: FinanceTransaction) -> TransactionOut:
    return TransactionOut(
        id=tx.id,
        project_id=tx.project_id,
        tx_type=tx.tx_type,
        amount=_fmt(tx.amount),
        currency=tx.currency,
        description=tx.description,
        budget_item_id=tx.budget_item_id,
        reimbursement_id=tx.reimbursement_id,
        receipt_file_ref=tx.receipt_file_ref,
        occurred_at=tx.occurred_at,
    )


def _reimb_to_out(r: Reimbursement) -> ReimbursementOut:
    return ReimbursementOut(
        id=r.id,
        project_id=r.project_id,
        requester_user_id=r.requester_user_id,
        requester_division_id=r.requester_division_id,
        budget_item_id=r.budget_item_id,
        title=r.title,
        amount=_fmt(r.amount),
        expense_date=r.expense_date,
        receipt_file_ref=r.receipt_file_ref,
        requires_coordinator_approval=r.requires_coordinator_approval,
        status=r.status,
        coordinator_reviewed_by=r.coordinator_reviewed_by,
        treasurer_verified_by=r.treasurer_verified_by,
        rejection_reason=r.rejection_reason,
        created_at=r.created_at,
    )


async def _hydrate_budget(db: AsyncSession, budget: Budget) -> BudgetOut:
    items = (
        await db.scalars(
            select(BudgetItem)
            .where(BudgetItem.budget_id == budget.id)
            .order_by(BudgetItem.created_at.asc())
        )
    ).all()
    total_est = sum((i.estimated_total for i in items), Decimal("0.00"))
    variance = budget.budget_cap - total_est
    return BudgetOut(
        id=budget.id,
        project_id=budget.project_id,
        title=budget.title,
        budget_cap=_fmt(budget.budget_cap),
        total_estimated=_fmt(total_est),
        cap_variance=_fmt(variance),
        status=budget.status,
        approved_by=budget.approved_by,
        approved_at=budget.approved_at,
        version=budget.version,
        items=[
            BudgetItemOut(
                id=i.id,
                budget_id=i.budget_id,
                division_id=i.division_id,
                source_type=i.source_type,
                name=i.name,
                category=i.category,
                quantity=i.quantity,
                unit_price=_fmt(i.unit_price),
                estimated_total=_fmt(i.estimated_total),
                status=i.status,
            )
            for i in items
        ],
    )


async def list_budgets(db: AsyncSession, *, ctx: ProjectContext) -> list[BudgetOut]:
    if not _can_read_finance(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak memiliki izin melihat RAB proyek.",
            status_code=403,
        )
    rows = (
        await db.scalars(
            select(Budget)
            .where(Budget.project_id == ctx.project.id)
            .order_by(Budget.created_at.asc())
        )
    ).all()
    return [await _hydrate_budget(db, b) for b in rows]


async def create_budget(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    payload: CreateBudgetRequest,
) -> BudgetOut:
    if not _can_manage_finance(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Hanya Bendahara atau Ketua yang dapat membuat RAB.",
            status_code=403,
        )
    b = Budget(
        project_id=ctx.project.id,
        title=payload.title.strip(),
        budget_cap=payload.budget_cap.quantize(Decimal("0.01")),
        status="draft",
    )
    db.add(b)
    await db.commit()
    await db.refresh(b)
    return await _hydrate_budget(db, b)


async def add_budget_item(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    budget_id: uuid.UUID,
    payload: CreateBudgetItemRequest,
) -> BudgetOut:
    if not _can_manage_finance(ctx) and ctx.role != ProjectRole.DIVISION_COORDINATOR:
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Hanya Bendahara, Ketua, atau Koordinator Divisi yang dapat menambah pos RAB.",
            status_code=403,
        )
    budget = await db.scalar(
        select(Budget).where(Budget.id == budget_id, Budget.project_id == ctx.project.id)
    )
    if budget is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="RAB tidak ditemukan.",
            status_code=404,
        )
    unit_price = payload.unit_price.quantize(Decimal("0.01"))
    est_total = (Decimal(payload.quantity) * unit_price).quantize(Decimal("0.01"))

    db.add(
        BudgetItem(
            project_id=ctx.project.id,
            budget_id=budget.id,
            division_id=payload.division_id or ctx.division_id,
            source_type="manual",
            name=payload.name.strip(),
            category=payload.category.strip(),
            quantity=payload.quantity,
            unit_price=unit_price,
            estimated_total=est_total,
            status="draft",
        )
    )
    await db.commit()
    await db.refresh(budget)
    return await _hydrate_budget(db, budget)


async def approve_budget(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    budget_id: uuid.UUID,
) -> BudgetOut:
    """Only Project Leader can approve final RAB (README §6.4 & REQUIREMENT FR-09)."""
    budget = await db.scalar(
        select(Budget).where(Budget.id == budget_id, Budget.project_id == ctx.project.id)
    )
    if budget is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="RAB tidak ditemukan.",
            status_code=404,
        )
    budget.status = "approved"
    budget.approved_by = ctx.user.id
    budget.approved_at = datetime.now(UTC)
    budget.version += 1

    await db.execute(
        update(BudgetItem)
        .where(BudgetItem.budget_id == budget.id)
        .values(status="approved")
        .execution_options(synchronize_session=False)
    )
    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="budget.approve",
        resource_type="budget",
        resource_id=budget.id,
    )
    await db.commit()
    await db.refresh(budget)
    return await _hydrate_budget(db, budget)


async def record_transaction(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    payload: CreateTransactionRequest,
    idempotency_key: str | None = None,
) -> TransactionOut:
    if not _can_manage_finance(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Hanya Bendahara atau Ketua yang dapat mencatat transaksi kas.",
            status_code=403,
        )
    if idempotency_key:
        existing = await db.scalar(
            select(FinanceTransaction).where(
                FinanceTransaction.project_id == ctx.project.id,
                FinanceTransaction.idempotency_key == idempotency_key,
            )
        )
        if existing is not None:
            return _tx_to_out(existing)

    tx = FinanceTransaction(
        project_id=ctx.project.id,
        budget_item_id=payload.budget_item_id,
        tx_type=payload.tx_type.value,
        amount=payload.amount.quantize(Decimal("0.01")),
        currency="IDR",
        description=payload.description.strip(),
        receipt_file_ref=payload.receipt_file_ref,
        idempotency_key=idempotency_key,
        recorded_by=ctx.user.id,
        occurred_at=payload.occurred_at or datetime.now(UTC),
    )
    db.add(tx)
    await db.flush()
    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="finance.transaction.create",
        resource_type="finance_transaction",
        resource_id=tx.id,
        summary={"tx_type": tx.tx_type, "amount": _fmt(tx.amount)},
    )
    await db.commit()
    await db.refresh(tx)
    return _tx_to_out(tx)


async def list_transactions_and_summary(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
) -> dict[str, object]:
    if not _can_read_finance(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak memiliki izin melihat buku kas proyek.",
            status_code=403,
        )
    txs = (
        await db.scalars(
            select(FinanceTransaction)
            .where(FinanceTransaction.project_id == ctx.project.id)
            .order_by(FinanceTransaction.occurred_at.desc())
        )
    ).all()
    total_income = sum((t.amount for t in txs if t.tx_type == "income"), Decimal("0.00"))
    total_expense = sum((t.amount for t in txs if t.tx_type == "expense"), Decimal("0.00"))
    balance = total_income - total_expense
    return {
        "currency": "IDR",
        "total_income": _fmt(total_income),
        "total_expense": _fmt(total_expense),
        "cash_balance": _fmt(balance),
        "transactions": [_tx_to_out(t).model_dump(mode="json") for t in txs],
    }


async def submit_reimbursement(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    payload: SubmitReimbursementRequest,
) -> ReimbursementOut:
    """Two-path reimbursement routing (README.md §14.4).

    - Within linked approved/draft RAB item cap -> directly 'pending_treasurer'.
    - Outside RAB (no budget_item_id) OR amount > item estimated_total -> 'pending_coordinator'.
    """
    amount = payload.amount.quantize(Decimal("0.01"))
    requires_coord = True
    if payload.budget_item_id is not None:
        b_item = await db.scalar(
            select(BudgetItem).where(
                BudgetItem.id == payload.budget_item_id,
                BudgetItem.project_id == ctx.project.id,
            )
        )
        if b_item is None:
            raise AppError(
                code=ErrorCode.RESOURCE_NOT_FOUND,
                message="Pos RAB yang dirujuk tidak ditemukan.",
                status_code=404,
            )
        if amount <= b_item.estimated_total:
            requires_coord = False

    reimb = Reimbursement(
        project_id=ctx.project.id,
        requester_user_id=ctx.user.id,
        requester_division_id=ctx.division_id,
        budget_item_id=payload.budget_item_id,
        title=payload.title.strip(),
        amount=amount,
        expense_date=payload.expense_date,
        receipt_file_ref=payload.receipt_file_ref,
        requires_coordinator_approval=requires_coord,
        status="pending_coordinator" if requires_coord else "pending_treasurer",
    )
    db.add(reimb)
    await db.flush()
    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="reimbursement.submit",
        resource_type="reimbursement",
        resource_id=reimb.id,
        summary={"amount": _fmt(amount), "requires_coordinator": requires_coord},
    )
    await db.commit()
    await db.refresh(reimb)
    return _reimb_to_out(reimb)


async def list_reimbursements(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
) -> list[ReimbursementOut]:
    stmt = select(Reimbursement).where(Reimbursement.project_id == ctx.project.id)
    if _can_read_finance(ctx):
        pass
    elif ctx.role == ProjectRole.DIVISION_COORDINATOR and ctx.division_id is not None:
        stmt = stmt.where(
            (Reimbursement.requester_division_id == ctx.division_id)
            | (Reimbursement.requester_user_id == ctx.user.id)
        )
    else:
        stmt = stmt.where(Reimbursement.requester_user_id == ctx.user.id)
    rows = (await db.scalars(stmt.order_by(Reimbursement.created_at.desc()))).all()
    return [_reimb_to_out(r) for r in rows]


async def coordinator_review_reimbursement(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    reimbursement_id: uuid.UUID,
) -> ReimbursementOut:
    reimb = await db.scalar(
        select(Reimbursement).where(
            Reimbursement.id == reimbursement_id,
            Reimbursement.project_id == ctx.project.id,
        )
    )
    if reimb is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Pengajuan reimbursement tidak ditemukan.",
            status_code=404,
        )
    is_own_coord = (
        ctx.role == ProjectRole.DIVISION_COORDINATOR
        and ctx.division_id == reimb.requester_division_id
    )
    if ctx.role != ProjectRole.PROJECT_LEADER and not is_own_coord:
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Hanya Koordinator divisi pengaju atau Ketua yang dapat menyetujui tahap ini.",
            status_code=403,
        )
    if reimb.status != "pending_coordinator":
        raise AppError(
            code=ErrorCode.INVALID_STATE_TRANSITION,
            message="Reimbursement tidak menunggu persetujuan koordinator.",
            status_code=409,
        )
    reimb.status = "pending_treasurer"
    reimb.coordinator_reviewed_by = ctx.user.id
    reimb.coordinator_reviewed_at = datetime.now(UTC)
    reimb.version += 1
    await db.commit()
    await db.refresh(reimb)
    return _reimb_to_out(reimb)


async def treasurer_verify_reimbursement(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    reimbursement_id: uuid.UUID,
) -> tuple[ReimbursementOut, TransactionOut]:
    """Atomic verification preventing concurrent double-commit of FinanceTransaction."""
    if not _can_manage_finance(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Hanya Bendahara atau Ketua yang dapat memverifikasi reimbursement.",
            status_code=403,
        )
    reimb = await db.scalar(
        select(Reimbursement).where(
            Reimbursement.id == reimbursement_id,
            Reimbursement.project_id == ctx.project.id,
        )
    )
    if reimb is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Pengajuan reimbursement tidak ditemukan.",
            status_code=404,
        )
    if reimb.status != "pending_treasurer":
        raise AppError(
            code=ErrorCode.INVALID_STATE_TRANSITION,
            message="Reimbursement belum siap diverifikasi Bendahara atau sudah diproses.",
            status_code=409,
        )

    now = datetime.now(UTC)
    # Atomic conditional state transition guarantees at most ONE transaction is ever created!
    res = await db.execute(
        update(Reimbursement)
        .where(
            Reimbursement.id == reimb.id,
            Reimbursement.status == "pending_treasurer",
        )
        .values(
            status="verified",
            treasurer_verified_by=ctx.user.id,
            treasurer_verified_at=now,
            version=reimb.version + 1,
        )
        .execution_options(synchronize_session=False)
    )
    if getattr(res, "rowcount", 0) != 1:
        await db.rollback()
        raise AppError(
            code=ErrorCode.INVALID_STATE_TRANSITION,
            message="Reimbursement sudah diverifikasi oleh permintaan lain.",
            status_code=409,
        )

    tx = FinanceTransaction(
        project_id=ctx.project.id,
        budget_item_id=reimb.budget_item_id,
        reimbursement_id=reimb.id,
        tx_type="expense",
        amount=reimb.amount,
        currency="IDR",
        description=f"Reimbursement: {reimb.title}",
        receipt_file_ref=reimb.receipt_file_ref,
        idempotency_key=f"reimb-{reimb.id}",
        recorded_by=ctx.user.id,
        occurred_at=now,
    )
    db.add(tx)
    await db.flush()
    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="reimbursement.verify",
        resource_type="reimbursement",
        resource_id=reimb.id,
        summary={"transaction_id": str(tx.id), "amount": _fmt(reimb.amount)},
    )
    await db.commit()
    await db.refresh(reimb)
    await db.refresh(tx)
    return _reimb_to_out(reimb), _tx_to_out(tx)


async def reject_reimbursement(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    reimbursement_id: uuid.UUID,
    reason: str,
) -> ReimbursementOut:
    reimb = await db.scalar(
        select(Reimbursement).where(
            Reimbursement.id == reimbursement_id,
            Reimbursement.project_id == ctx.project.id,
        )
    )
    if reimb is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Pengajuan reimbursement tidak ditemukan.",
            status_code=404,
        )
    is_own_coord = (
        ctx.role == ProjectRole.DIVISION_COORDINATOR
        and ctx.division_id == reimb.requester_division_id
    )
    if not _can_manage_finance(ctx) and not is_own_coord:
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak memiliki izin menolak reimbursement ini.",
            status_code=403,
        )
    if reimb.status in {"verified", "rejected"}:
        raise AppError(
            code=ErrorCode.INVALID_STATE_TRANSITION,
            message="Reimbursement sudah berstatus final.",
            status_code=409,
        )
    reimb.status = "rejected"
    reimb.rejection_reason = reason.strip()
    reimb.version += 1
    await db.commit()
    await db.refresh(reimb)
    return _reimb_to_out(reimb)


async def preview_spreadsheet_import(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    budget_id: uuid.UUID,
    filename: str,
    raw_bytes: bytes,
) -> dict[str, object]:
    """Parse CSV or XLSX into a preview batch without committing to RAB yet."""
    if not _can_manage_finance(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Hanya Bendahara atau Ketua yang dapat mengimpor spreadsheet RAB.",
            status_code=403,
        )
    budget = await db.scalar(
        select(Budget).where(Budget.id == budget_id, Budget.project_id == ctx.project.id)
    )
    if budget is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="RAB tidak ditemukan.",
            status_code=404,
        )

    raw_rows: list[tuple[int, list[object]]] = []
    lower_name = filename.lower()
    if lower_name.endswith(".csv"):
        text_stream = io.StringIO(raw_bytes.decode("utf-8-sig"))
        reader = csv.reader(text_stream)
        for idx, row in enumerate(reader, start=1):
            if idx == 1:
                continue  # header row
            raw_rows.append((idx, list(row)))
    elif lower_name.endswith(".xlsx"):
        wb = load_workbook(io.BytesIO(raw_bytes), read_only=True, data_only=True)
        ws = wb.active
        if ws is not None:
            for idx, row in enumerate(ws.iter_rows(values_only=True), start=1):
                if idx == 1:
                    continue
                raw_rows.append((idx, list(row)))
    else:
        raise AppError(
            code=ErrorCode.UNSUPPORTED_FILE_TYPE,
            message="Format file harus .xlsx atau .csv.",
            status_code=400,
        )

    parsed: list[dict[str, object]] = []
    errors: list[dict[str, object]] = []
    for row_num, cols in raw_rows:
        if not cols or all(c is None or str(c).strip() == "" for c in cols):
            continue
        try:
            name = str(cols[0]).strip()
            category = str(cols[1]).strip() if len(cols) > 1 and cols[1] else "operational"
            qty = int(str(cols[2]).strip()) if len(cols) > 2 else 0
            unit_price = Decimal(str(cols[3]).strip()) if len(cols) > 3 else Decimal("-1")
            if not name or qty < 1 or unit_price < 0:
                raise ValueError("Nama wajib, quantity >= 1, dan unit_price >= 0.")
            parsed.append(
                {
                    "name": name,
                    "category": category,
                    "quantity": qty,
                    "unit_price": _fmt(unit_price),
                    "estimated_total": _fmt(Decimal(qty) * unit_price),
                }
            )
        except (ValueError, InvalidOperation, IndexError) as exc:
            errors.append({"row": row_num, "error": str(exc)})

    batch = FinanceImportBatch(
        project_id=ctx.project.id,
        budget_id=budget.id,
        uploaded_by=ctx.user.id,
        filename=filename[:255],
        parsed_rows_json=parsed,
        errors_json=errors,
        status="preview",
    )
    db.add(batch)
    await db.commit()
    await db.refresh(batch)
    return {
        "batch_id": str(batch.id),
        "status": batch.status,
        "valid_count": len(parsed),
        "error_count": len(errors),
        "parsed_rows": parsed,
        "errors": errors,
    }


async def commit_spreadsheet_import(
    db: AsyncSession,
    *,
    ctx: ProjectContext,
    batch_id: uuid.UUID,
) -> dict[str, object]:
    if not _can_manage_finance(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Hanya Bendahara atau Ketua yang dapat melakukan commit impor RAB.",
            status_code=403,
        )
    batch = await db.scalar(
        select(FinanceImportBatch).where(
            FinanceImportBatch.id == batch_id,
            FinanceImportBatch.project_id == ctx.project.id,
        )
    )
    if batch is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Batch impor tidak ditemukan.",
            status_code=404,
        )
    if batch.status != "preview":
        raise AppError(
            code=ErrorCode.INVALID_STATE_TRANSITION,
            message="Batch impor sudah pernah di-commit.",
            status_code=409,
        )

    created = 0
    for row in batch.parsed_rows_json:
        qty = int(row["quantity"])
        unit_price = Decimal(str(row["unit_price"]))
        db.add(
            BudgetItem(
                project_id=ctx.project.id,
                budget_id=batch.budget_id,
                source_type="excel_import",
                source_id=batch.id,
                name=str(row["name"]),
                category=str(row.get("category") or "operational"),
                quantity=qty,
                unit_price=unit_price,
                estimated_total=(Decimal(qty) * unit_price).quantize(Decimal("0.01")),
                status="draft",
            )
        )
        created += 1

    batch.status = "committed"
    record_audit(
        db,
        actor_user_id=ctx.user.id,
        project_id=ctx.project.id,
        action="finance.import.commit",
        resource_type="finance_import_batch",
        resource_id=batch.id,
        summary={"imported_items": created},
    )
    await db.commit()
    return {"batch_id": str(batch.id), "status": "committed", "imported_items": created}


async def export_finance_xlsx(db: AsyncSession, *, ctx: ProjectContext) -> bytes:
    if not _can_read_finance(ctx):
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Anda tidak memiliki izin mengekspor laporan keuangan.",
            status_code=403,
        )
    wb = Workbook()
    ws_rab = wb.active
    assert ws_rab is not None
    ws_rab.title = "RAB"
    ws_rab.append(
        ["Nama Pos", "Kategori", "Sumber", "Qty", "Harga Satuan (IDR)", "Total (IDR)", "Status"]
    )

    items = (
        await db.scalars(
            select(BudgetItem)
            .where(BudgetItem.project_id == ctx.project.id)
            .order_by(BudgetItem.created_at.asc())
        )
    ).all()
    for item in items:
        ws_rab.append(
            [
                item.name,
                item.category,
                item.source_type,
                item.quantity,
                float(item.unit_price),
                float(item.estimated_total),
                item.status,
            ]
        )

    ws_tx = wb.create_sheet("Buku Kas")
    ws_tx.append(["Tanggal (UTC)", "Tipe", "Deskripsi", "Nominal (IDR)"])
    txs = (
        await db.scalars(
            select(FinanceTransaction)
            .where(FinanceTransaction.project_id == ctx.project.id)
            .order_by(FinanceTransaction.occurred_at.asc())
        )
    ).all()
    for tx in txs:
        ws_tx.append([tx.occurred_at.isoformat(), tx.tx_type, tx.description, float(tx.amount)])

    buf = io.BytesIO()
    wb.save(buf)
    return buf.getvalue()
