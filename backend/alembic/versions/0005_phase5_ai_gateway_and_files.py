"""Phase 5: ai_jobs, ai_usage_quotas, file_objects

Revision ID: 0005_phase5
Revises: 0004_phase4
Create Date: 2026-12-09 10:30:00
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op
from app.db.base import UUIDBinary

revision: str = "0005_phase5"
down_revision: str | None = "0004_phase4"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "ai_jobs",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("operation_key", sa.String(64), nullable=False),
        sa.Column(
            "requester_user_id",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("source_resource_type", sa.String(64), nullable=True),
        sa.Column("source_resource_id", UUIDBinary(), nullable=True),
        sa.Column("provider_used", sa.String(32), nullable=True),
        sa.Column("model_used", sa.String(100), nullable=True),
        sa.Column("fallback_used", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column("status", sa.String(24), nullable=False, server_default="queued"),
        sa.Column("context_meta_json", sa.JSON(), nullable=False),
        sa.Column("output_json", sa.JSON(), nullable=True),
        sa.Column("error_code", sa.String(64), nullable=True),
        sa.Column("latency_ms", sa.Integer(), nullable=True),
        sa.Column(
            "reviewer_user_id",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("reviewed_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("reviewer_notes", sa.Text(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index(
        "ix_ai_jobs_project_op_status", "ai_jobs", ["project_id", "operation_key", "status"]
    )

    op.create_table(
        "ai_usage_quotas",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "user_id",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("operation_key", sa.String(64), nullable=False),
        sa.Column("usage_date", sa.String(10), nullable=False),
        sa.Column("usage_count", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.UniqueConstraint(
            "project_id",
            "user_id",
            "operation_key",
            "usage_date",
            name="uq_ai_quota_proj_user_op_date",
        ),
    )

    op.create_table(
        "file_objects",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "uploaded_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("category", sa.String(64), nullable=False, server_default="general"),
        sa.Column("visibility", sa.String(32), nullable=False, server_default="all_committee"),
        sa.Column("original_filename", sa.String(255), nullable=False),
        sa.Column("object_key", sa.String(255), nullable=False),
        sa.Column("mime_type", sa.String(128), nullable=False),
        sa.Column("size_bytes", sa.Integer(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.UniqueConstraint("object_key", name="uq_file_objects_object_key"),
    )
    op.create_index("ix_file_objects_project_cat", "file_objects", ["project_id", "category"])


def downgrade() -> None:
    op.drop_table("file_objects")
    op.drop_table("ai_usage_quotas")
    op.drop_table("ai_jobs")
