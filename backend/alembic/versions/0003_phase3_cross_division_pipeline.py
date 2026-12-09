"""Phase 3: documents, blueprint, logistics, finance, reimbursements, excel import

Revision ID: 0003_phase3
Revises: 0002_phase2
Create Date: 2026-12-09 09:30:00
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op
from app.db.base import UUIDBinary

revision: str = "0003_phase3"
down_revision: str | None = "0002_phase2"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "document_requests",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "requester_user_id",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column(
            "requester_division_id",
            UUIDBinary(),
            sa.ForeignKey("divisions.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("letter_type", sa.String(64), nullable=False),
        sa.Column("title", sa.String(200), nullable=False),
        sa.Column("notes", sa.Text(), nullable=True),
        sa.Column("status", sa.String(32), nullable=False, server_default="queued"),
        sa.Column("draft_file_ref", sa.String(255), nullable=True),
        sa.Column(
            "approved_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("approved_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("internal_stamp_code", sa.String(64), nullable=True),
        sa.Column("revision_notes", sa.Text(), nullable=True),
        sa.Column("version", sa.Integer(), nullable=False, server_default="1"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index(
        "ix_doc_requests_project_status",
        "document_requests",
        ["project_id", "status", "created_at"],
    )

    op.create_table(
        "project_documents",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "division_id",
            UUIDBinary(),
            sa.ForeignKey("divisions.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("category", sa.String(64), nullable=False),
        sa.Column("title", sa.String(200), nullable=False),
        sa.Column("visibility", sa.String(32), nullable=False, server_default="all_committee"),
        sa.Column("file_key", sa.String(255), nullable=False),
        sa.Column(
            "uploaded_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("current_version", sa.Integer(), nullable=False, server_default="1"),
        sa.Column("internal_stamp_code", sa.String(64), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_project_docs_project_cat", "project_documents", ["project_id", "category"])

    op.create_table(
        "document_versions",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "document_id",
            UUIDBinary(),
            sa.ForeignKey("project_documents.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("version_number", sa.Integer(), nullable=False),
        sa.Column("file_key", sa.String(255), nullable=False),
        sa.Column(
            "uploaded_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("notes", sa.Text(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_doc_versions_doc", "document_versions", ["document_id", "version_number"])

    op.create_table(
        "blueprint_layouts",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("name", sa.String(200), nullable=False),
        sa.Column("room_width", sa.Numeric(10, 2), nullable=False),
        sa.Column("room_height", sa.Numeric(10, 2), nullable=False),
        sa.Column("unit", sa.String(16), nullable=False, server_default="meter"),
        sa.Column("room_shape", sa.String(32), nullable=False, server_default="rectangle"),
        sa.Column("geometry_json", sa.JSON(), nullable=False),
        sa.Column("status", sa.String(24), nullable=False, server_default="draft"),
        sa.Column(
            "created_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column(
            "confirmed_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("confirmed_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("version", sa.Integer(), nullable=False, server_default="1"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_blueprints_project_status", "blueprint_layouts", ["project_id", "status"])

    op.create_table(
        "blueprint_elements",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "blueprint_id",
            UUIDBinary(),
            sa.ForeignKey("blueprint_layouts.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("source_element_id", sa.String(100), nullable=False),
        sa.Column("element_type", sa.String(64), nullable=False),
        sa.Column("label", sa.String(200), nullable=False),
        sa.Column("x", sa.Numeric(10, 2), nullable=False),
        sa.Column("y", sa.Numeric(10, 2), nullable=False),
        sa.Column("width", sa.Numeric(10, 2), nullable=False),
        sa.Column("height", sa.Numeric(10, 2), nullable=False),
        sa.Column("quantity", sa.Integer(), nullable=False, server_default="1"),
        sa.UniqueConstraint("blueprint_id", "source_element_id", name="uq_bp_elem_bp_source"),
    )

    op.create_table(
        "logistics_items",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "division_id",
            UUIDBinary(),
            sa.ForeignKey("divisions.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("name", sa.String(200), nullable=False),
        sa.Column("unit", sa.String(32), nullable=False, server_default="unit"),
        sa.Column("quantity", sa.Integer(), nullable=False, server_default="1"),
        sa.Column("cost_category", sa.String(24), nullable=False, server_default="available"),
        sa.Column("borrow_source", sa.String(64), nullable=True),
        sa.Column("estimated_unit_price", sa.Numeric(15, 2), nullable=False, server_default="0.00"),
        sa.Column("estimated_total", sa.Numeric(15, 2), nullable=False, server_default="0.00"),
        sa.Column("vendor_name", sa.String(200), nullable=True),
        sa.Column("readiness_status", sa.String(32), nullable=False, server_default="unchecked"),
        sa.Column("notes", sa.Text(), nullable=True),
        sa.Column("source_blueprint_id", UUIDBinary(), nullable=True),
        sa.Column("source_element_id", sa.String(100), nullable=True),
        sa.Column("sync_status", sa.String(24), nullable=False, server_default="manual"),
        sa.Column("version", sa.Integer(), nullable=False, server_default="1"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index(
        "ix_logistics_items_project_cat_status",
        "logistics_items",
        ["project_id", "cost_category", "readiness_status"],
    )
    op.create_index(
        "ix_logistics_items_project_source",
        "logistics_items",
        ["project_id", "source_element_id"],
    )

    op.create_table(
        "logistics_checkouts",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "item_id",
            UUIDBinary(),
            sa.ForeignKey("logistics_items.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("action_type", sa.String(16), nullable=False),
        sa.Column("quantity", sa.Integer(), nullable=False),
        sa.Column(
            "pic_user_id",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("condition_notes", sa.Text(), nullable=True),
        sa.Column("occurred_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index(
        "ix_logistics_checkouts_item", "logistics_checkouts", ["item_id", "occurred_at"]
    )

    op.create_table(
        "budgets",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("title", sa.String(200), nullable=False),
        sa.Column("budget_cap", sa.Numeric(15, 2), nullable=False, server_default="0.00"),
        sa.Column("status", sa.String(24), nullable=False, server_default="draft"),
        sa.Column(
            "approved_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("approved_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("version", sa.Integer(), nullable=False, server_default="1"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_budgets_project_status", "budgets", ["project_id", "status"])

    op.create_table(
        "budget_items",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "budget_id",
            UUIDBinary(),
            sa.ForeignKey("budgets.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "division_id",
            UUIDBinary(),
            sa.ForeignKey("divisions.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("source_type", sa.String(24), nullable=False, server_default="manual"),
        sa.Column("source_id", UUIDBinary(), nullable=True),
        sa.Column("name", sa.String(200), nullable=False),
        sa.Column("category", sa.String(64), nullable=False, server_default="operational"),
        sa.Column("quantity", sa.Integer(), nullable=False, server_default="1"),
        sa.Column("unit_price", sa.Numeric(15, 2), nullable=False, server_default="0.00"),
        sa.Column("estimated_total", sa.Numeric(15, 2), nullable=False, server_default="0.00"),
        sa.Column("status", sa.String(24), nullable=False, server_default="draft"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index(
        "ix_budget_items_project_status_div",
        "budget_items",
        ["project_id", "status", "division_id"],
    )

    op.create_table(
        "finance_transactions",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "budget_item_id",
            UUIDBinary(),
            sa.ForeignKey("budget_items.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("reimbursement_id", UUIDBinary(), nullable=True),
        sa.Column("tx_type", sa.String(16), nullable=False),
        sa.Column("amount", sa.Numeric(15, 2), nullable=False),
        sa.Column("currency", sa.String(8), nullable=False, server_default="IDR"),
        sa.Column("description", sa.String(255), nullable=False),
        sa.Column("receipt_file_ref", sa.String(255), nullable=True),
        sa.Column("idempotency_key", sa.String(128), nullable=True),
        sa.Column("reversal_of_id", UUIDBinary(), nullable=True),
        sa.Column(
            "recorded_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("occurred_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.UniqueConstraint("project_id", "idempotency_key", name="uq_fin_tx_project_idem"),
    )
    op.create_index(
        "ix_fin_tx_project_occurred",
        "finance_transactions",
        ["project_id", "occurred_at", "tx_type"],
    )

    op.create_table(
        "reimbursements",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "requester_user_id",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column(
            "requester_division_id",
            UUIDBinary(),
            sa.ForeignKey("divisions.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column(
            "budget_item_id",
            UUIDBinary(),
            sa.ForeignKey("budget_items.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("title", sa.String(200), nullable=False),
        sa.Column("amount", sa.Numeric(15, 2), nullable=False),
        sa.Column("expense_date", sa.DateTime(timezone=True), nullable=False),
        sa.Column("receipt_file_ref", sa.String(255), nullable=True),
        sa.Column(
            "requires_coordinator_approval",
            sa.Boolean(),
            nullable=False,
            server_default=sa.false(),
        ),
        sa.Column("status", sa.String(32), nullable=False, server_default="pending_treasurer"),
        sa.Column(
            "coordinator_reviewed_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("coordinator_reviewed_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column(
            "treasurer_verified_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("treasurer_verified_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("rejection_reason", sa.Text(), nullable=True),
        sa.Column("version", sa.Integer(), nullable=False, server_default="1"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index(
        "ix_reimbursements_project_status",
        "reimbursements",
        ["project_id", "status", "created_at"],
    )

    op.create_table(
        "finance_import_batches",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "budget_id",
            UUIDBinary(),
            sa.ForeignKey("budgets.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "uploaded_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("filename", sa.String(255), nullable=False),
        sa.Column("parsed_rows_json", sa.JSON(), nullable=False),
        sa.Column("errors_json", sa.JSON(), nullable=False),
        sa.Column("status", sa.String(24), nullable=False, server_default="preview"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )


def downgrade() -> None:
    op.drop_table("finance_import_batches")
    op.drop_table("reimbursements")
    op.drop_table("finance_transactions")
    op.drop_table("budget_items")
    op.drop_table("budgets")
    op.drop_table("logistics_checkouts")
    op.drop_table("logistics_items")
    op.drop_table("blueprint_elements")
    op.drop_table("blueprint_layouts")
    op.drop_table("document_versions")
    op.drop_table("project_documents")
    op.drop_table("document_requests")
