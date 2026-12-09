"""Phase 6: certificates & project_exports

Revision ID: 0006_phase6
Revises: 0005_phase5
Create Date: 2026-12-09 11:00:00
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op
from app.db.base import UUIDBinary

revision: str = "0006_phase6"
down_revision: str | None = "0005_phase5"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "certificates",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "recipient_user_id",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("title", sa.String(200), nullable=False),
        sa.Column(
            "file_object_id",
            UUIDBinary(),
            sa.ForeignKey("file_objects.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("status", sa.String(24), nullable=False, server_default="issued"),
        sa.Column(
            "uploaded_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index(
        "ix_certificates_project_recipient", "certificates", ["project_id", "recipient_user_id"]
    )

    op.create_table(
        "project_exports",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "requested_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("export_format", sa.String(24), nullable=False, server_default="json"),
        sa.Column("included_scopes_json", sa.JSON(), nullable=False),
        sa.Column("status", sa.String(24), nullable=False, server_default="ready"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )


def downgrade() -> None:
    op.drop_table("project_exports")
    op.drop_table("certificates")
