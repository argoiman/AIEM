"""Phase 1: identity, sessions, projects, divisions, invitations, audit logs

Revision ID: 0001_phase1
Revises:
Create Date: 2026-12-09 08:35:00
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op
from app.db.base import UUIDBinary

revision: str = "0001_phase1"
down_revision: str | None = None
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "users",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column("email", sa.String(255), nullable=False),
        sa.Column("full_name", sa.String(150), nullable=False),
        sa.Column("username", sa.String(80), nullable=True),
        sa.Column("avatar_url", sa.String(512), nullable=True),
        sa.Column("password_hash", sa.String(255), nullable=True),
        sa.Column("google_sub", sa.String(255), nullable=True),
        sa.Column("is_active", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.UniqueConstraint("email", name="uq_users_email"),
        sa.UniqueConstraint("username", name="uq_users_username"),
        sa.UniqueConstraint("google_sub", name="uq_users_google_sub"),
    )

    op.create_table(
        "auth_sessions",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "user_id",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("token_family_id", UUIDBinary(), nullable=False),
        sa.Column("refresh_token_hash", sa.String(64), nullable=False),
        sa.Column("user_agent", sa.String(255), nullable=True),
        sa.Column("ip_address", sa.String(64), nullable=True),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("rotated_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("revoked_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.UniqueConstraint("refresh_token_hash", name="uq_auth_sessions_refresh_hash"),
    )
    op.create_index("ix_auth_sessions_token_family", "auth_sessions", ["token_family_id"])
    op.create_index("ix_auth_sessions_user_revoked", "auth_sessions", ["user_id", "revoked_at"])

    op.create_table(
        "projects",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column("name", sa.String(200), nullable=False),
        sa.Column("description", sa.Text(), nullable=True),
        sa.Column("event_date", sa.DateTime(timezone=True), nullable=True),
        sa.Column("location_text", sa.String(255), nullable=True),
        sa.Column("location_lat", sa.Numeric(10, 7), nullable=True),
        sa.Column("location_lng", sa.Numeric(10, 7), nullable=True),
        sa.Column("template_key", sa.String(64), nullable=False, server_default="custom"),
        sa.Column("status", sa.String(32), nullable=False, server_default="active"),
        sa.Column(
            "created_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("archived_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("version", sa.Integer(), nullable=False, server_default="1"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_projects_status_created", "projects", ["status", "created_at"])

    op.create_table(
        "divisions",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("name", sa.String(120), nullable=False),
        sa.Column("function_tags", sa.JSON(), nullable=False),
        sa.Column("status", sa.String(32), nullable=False, server_default="active"),
        sa.Column("archived_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("version", sa.Integer(), nullable=False, server_default="1"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_divisions_project_status", "divisions", ["project_id", "status"])

    op.create_table(
        "division_modules",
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
            sa.ForeignKey("divisions.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("module_key", sa.String(64), nullable=False),
        sa.Column("is_enabled", sa.Boolean(), nullable=False, server_default=sa.true()),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.UniqueConstraint("division_id", "module_key", name="uq_division_modules_div_key"),
    )
    op.create_index(
        "ix_division_modules_project_div", "division_modules", ["project_id", "division_id"]
    )

    op.create_table(
        "division_structure_logs",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("operation", sa.String(32), nullable=False),
        sa.Column(
            "actor_user_id",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("source_division_id", UUIDBinary(), nullable=True),
        sa.Column("target_division_id", UUIDBinary(), nullable=True),
        sa.Column("details_json", sa.JSON(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index(
        "ix_div_struct_logs_project_created",
        "division_structure_logs",
        ["project_id", "created_at"],
    )

    op.create_table(
        "project_members",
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
        sa.Column("role", sa.String(32), nullable=False),
        sa.Column(
            "division_id",
            UUIDBinary(),
            sa.ForeignKey("divisions.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("status", sa.String(32), nullable=False, server_default="active"),
        sa.Column("joined_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.UniqueConstraint("project_id", "user_id", name="uq_project_members_project_user"),
    )
    op.create_index("ix_project_members_user_status", "project_members", ["user_id", "status"])
    op.create_index(
        "ix_project_members_project_division", "project_members", ["project_id", "division_id"]
    )

    op.create_table(
        "invitations",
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
        sa.Column("target_role", sa.String(32), nullable=False),
        sa.Column("token_hash", sa.String(64), nullable=False),
        sa.Column(
            "created_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("used_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column(
            "used_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("revoked_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.UniqueConstraint("token_hash", name="uq_invitations_token_hash"),
    )
    op.create_index("ix_invitations_project_created", "invitations", ["project_id", "created_at"])

    op.create_table(
        "audit_logs",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column(
            "actor_user_id",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("simulated_role", sa.String(32), nullable=True),
        sa.Column("action", sa.String(100), nullable=False),
        sa.Column("resource_type", sa.String(64), nullable=False),
        sa.Column("resource_id", sa.String(64), nullable=True),
        sa.Column("summary_json", sa.JSON(), nullable=False),
        sa.Column("request_id", sa.String(64), nullable=False, server_default="-"),
        sa.Column("source", sa.String(32), nullable=False, server_default="api"),
        sa.Column("result", sa.String(32), nullable=False, server_default="success"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_audit_logs_project_created", "audit_logs", ["project_id", "created_at"])
    op.create_index("ix_audit_logs_resource", "audit_logs", ["resource_type", "resource_id"])


def downgrade() -> None:
    op.drop_table("audit_logs")
    op.drop_table("invitations")
    op.drop_table("project_members")
    op.drop_table("division_structure_logs")
    op.drop_table("division_modules")
    op.drop_table("divisions")
    op.drop_table("projects")
    op.drop_table("auth_sessions")
    op.drop_table("users")
