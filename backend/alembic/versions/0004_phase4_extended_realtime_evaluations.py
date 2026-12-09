"""Phase 4: pubdok, medical, security_ops, chat, evaluations & project_lineage

Revision ID: 0004_phase4
Revises: 0003_phase3
Create Date: 2026-12-09 10:00:00
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op
from app.db.base import UUIDBinary

revision: str = "0004_phase4"
down_revision: str | None = "0003_phase3"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "pubdok_requests",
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
        sa.Column("asset_type", sa.String(64), nullable=False),
        sa.Column("title", sa.String(200), nullable=False),
        sa.Column("description", sa.Text(), nullable=True),
        sa.Column("due_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("status", sa.String(24), nullable=False, server_default="queued"),
        sa.Column("result_url", sa.String(512), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_pubdok_req_project_status", "pubdok_requests", ["project_id", "status"])

    op.create_table(
        "shot_list_items",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "rundown_session_id",
            UUIDBinary(),
            sa.ForeignKey("rundown_sessions.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("moment_title", sa.String(200), nullable=False),
        sa.Column("shot_type", sa.String(32), nullable=False, server_default="photo"),
        sa.Column("is_captured", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column(
            "captured_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("captured_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index(
        "ix_shot_list_project_session", "shot_list_items", ["project_id", "rundown_session_id"]
    )

    op.create_table(
        "publication_links",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("title", sa.String(200), nullable=False),
        sa.Column("platform", sa.String(64), nullable=False),
        sa.Column("scheduled_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("post_url", sa.String(512), nullable=True),
        sa.Column("drive_folder_url", sa.String(512), nullable=True),
        sa.Column("status", sa.String(24), nullable=False, server_default="planned"),
        sa.Column(
            "created_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )

    op.create_table(
        "medical_supplies",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("name", sa.String(200), nullable=False),
        sa.Column("unit", sa.String(32), nullable=False, server_default="pcs"),
        sa.Column("initial_stock", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("current_stock", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("estimated_unit_cost", sa.Numeric(15, 2), nullable=False, server_default="0.00"),
        sa.Column("notes", sa.Text(), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_medical_supplies_project", "medical_supplies", ["project_id"])

    op.create_table(
        "medical_stock_movements",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "supply_id",
            UUIDBinary(),
            sa.ForeignKey("medical_supplies.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("movement_type", sa.String(16), nullable=False),
        sa.Column("quantity", sa.Integer(), nullable=False),
        sa.Column("notes", sa.Text(), nullable=True),
        sa.Column(
            "recorded_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("occurred_at", sa.DateTime(timezone=True), nullable=False),
    )

    op.create_table(
        "security_rules",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("title", sa.String(200), nullable=False),
        sa.Column("content", sa.Text(), nullable=False),
        sa.Column("status", sa.String(24), nullable=False, server_default="draft"),
        sa.Column(
            "created_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column(
            "approved_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("approved_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )

    op.create_table(
        "incident_reports",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("category", sa.String(64), nullable=False),
        sa.Column("location", sa.String(200), nullable=True),
        sa.Column("summary", sa.Text(), nullable=False),
        sa.Column("action_taken", sa.Text(), nullable=True),
        sa.Column("follow_up_status", sa.String(32), nullable=False, server_default="open"),
        sa.Column(
            "reported_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("occurred_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index(
        "ix_incident_reports_project", "incident_reports", ["project_id", "occurred_at"]
    )

    op.create_table(
        "emergency_broadcasts",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("title", sa.String(200), nullable=False),
        sa.Column("message", sa.Text(), nullable=False),
        sa.Column("scope", sa.String(64), nullable=False, server_default="all_committee"),
        sa.Column("is_active", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column(
            "sent_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column(
            "resolved_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("resolved_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )

    op.create_table(
        "chat_rooms",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("room_type", sa.String(32), nullable=False),
        sa.Column("name", sa.String(160), nullable=False),
        sa.Column(
            "division_id",
            UUIDBinary(),
            sa.ForeignKey("divisions.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column(
            "created_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_chat_rooms_project_type", "chat_rooms", ["project_id", "room_type"])

    op.create_table(
        "chat_room_members",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "room_id",
            UUIDBinary(),
            sa.ForeignKey("chat_rooms.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "user_id",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("joined_at", sa.DateTime(timezone=True), nullable=False),
        sa.UniqueConstraint("room_id", "user_id", name="uq_chat_room_members_pair"),
    )

    op.create_table(
        "chat_messages",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "room_id",
            UUIDBinary(),
            sa.ForeignKey("chat_rooms.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "sender_user_id",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("content", sa.Text(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index(
        "ix_chat_messages_room_created", "chat_messages", ["room_id", "created_at", "id"]
    )

    op.create_table(
        "project_evaluations",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("metrics_json", sa.JSON(), nullable=False),
        sa.Column("rule_based_findings_json", sa.JSON(), nullable=False),
        sa.Column("ai_narrative", sa.Text(), nullable=True),
        sa.Column("review_status", sa.String(24), nullable=False, server_default="draft"),
        sa.Column(
            "reviewed_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("reviewed_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.UniqueConstraint("project_id", name="uq_project_evaluations_project"),
    )

    op.create_table(
        "project_lineage",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "source_project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("copied_components_json", sa.JSON(), nullable=False),
        sa.Column(
            "created_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_project_lineage_project", "project_lineage", ["project_id"])


def downgrade() -> None:
    op.drop_table("project_lineage")
    op.drop_table("project_evaluations")
    op.drop_table("chat_messages")
    op.drop_table("chat_room_members")
    op.drop_table("chat_rooms")
    op.drop_table("emergency_broadcasts")
    op.drop_table("incident_reports")
    op.drop_table("security_rules")
    op.drop_table("medical_stock_movements")
    op.drop_table("medical_supplies")
    op.drop_table("publication_links")
    op.drop_table("shot_list_items")
    op.drop_table("pubdok_requests")
