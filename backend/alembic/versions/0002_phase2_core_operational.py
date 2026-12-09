"""Phase 2: tasks, task requests/dependencies, meeting notes v1.1, rundown & F1 delta

Revision ID: 0002_phase2
Revises: 0001_phase1
Create Date: 2026-12-09 09:00:00
"""

from collections.abc import Sequence

import sqlalchemy as sa

from alembic import op
from app.db.base import UUIDBinary

revision: str = "0002_phase2"
down_revision: str | None = "0001_phase1"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "tasks",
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
            sa.ForeignKey("divisions.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("title", sa.String(200), nullable=False),
        sa.Column("description", sa.Text(), nullable=True),
        sa.Column("priority", sa.String(16), nullable=False, server_default="medium"),
        sa.Column("status", sa.String(24), nullable=False, server_default="todo"),
        sa.Column("due_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("relative_deadline_days", sa.Integer(), nullable=True),
        sa.Column("source_type", sa.String(24), nullable=False, server_default="manual"),
        sa.Column("source_id", UUIDBinary(), nullable=True),
        sa.Column(
            "created_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("completed_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("version", sa.Integer(), nullable=False, server_default="1"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_tasks_project_status_due", "tasks", ["project_id", "status", "due_at"])
    op.create_index("ix_tasks_project_division", "tasks", ["project_id", "division_id"])

    op.create_table(
        "task_assignments",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "task_id",
            UUIDBinary(),
            sa.ForeignKey("tasks.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "user_id",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("assigned_at", sa.DateTime(timezone=True), nullable=False),
        sa.UniqueConstraint("task_id", "user_id", name="uq_task_assignments_task_user"),
    )
    op.create_index("ix_task_assignments_user_task", "task_assignments", ["user_id", "task_id"])

    op.create_table(
        "task_checklist_items",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "task_id",
            UUIDBinary(),
            sa.ForeignKey("tasks.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("title", sa.String(255), nullable=False),
        sa.Column("is_done", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column("sort_order", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("completed_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column(
            "completed_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_task_checklists_task", "task_checklist_items", ["task_id", "sort_order"])

    op.create_table(
        "task_reminders",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "task_id",
            UUIDBinary(),
            sa.ForeignKey("tasks.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("remind_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("target_scope", sa.String(16), nullable=False, server_default="pic"),
        sa.Column(
            "target_user_id",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("is_sent", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )

    op.create_table(
        "task_requests",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "task_id",
            UUIDBinary(),
            sa.ForeignKey("tasks.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "from_division_id",
            UUIDBinary(),
            sa.ForeignKey("divisions.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column(
            "to_division_id",
            UUIDBinary(),
            sa.ForeignKey("divisions.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column(
            "requested_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("status", sa.String(24), nullable=False, server_default="requested"),
        sa.Column("rejection_reason", sa.Text(), nullable=True),
        sa.Column(
            "responded_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("responded_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index(
        "ix_task_requests_project_to_div",
        "task_requests",
        ["project_id", "to_division_id", "status"],
    )

    op.create_table(
        "task_dependencies",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "task_id",
            UUIDBinary(),
            sa.ForeignKey("tasks.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "depends_on_task_id",
            UUIDBinary(),
            sa.ForeignKey("tasks.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.UniqueConstraint("task_id", "depends_on_task_id", name="uq_task_dependencies_pair"),
    )
    op.create_index(
        "ix_task_dependencies_project",
        "task_dependencies",
        ["project_id", "depends_on_task_id"],
    )

    op.create_table(
        "task_change_logs",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "task_id",
            UUIDBinary(),
            sa.ForeignKey("tasks.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "actor_user_id",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("field_name", sa.String(32), nullable=False),
        sa.Column("old_value", sa.String(255), nullable=True),
        sa.Column("new_value", sa.String(255), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index("ix_task_change_logs_task", "task_change_logs", ["task_id", "created_at"])

    op.create_table(
        "division_deliverables",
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
        sa.Column("title", sa.String(200), nullable=False),
        sa.Column("is_fulfilled", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column("fulfilled_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column(
            "fulfilled_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index(
        "ix_div_deliverables_project_div", "division_deliverables", ["project_id", "division_id"]
    )

    op.create_table(
        "meeting_notes",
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
        sa.Column("note_type", sa.String(32), nullable=False),
        sa.Column("title", sa.String(200), nullable=False),
        sa.Column("meeting_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("location_or_link", sa.String(255), nullable=True),
        sa.Column("agenda_json", sa.JSON(), nullable=False),
        sa.Column("follow_up_notes", sa.Text(), nullable=True),
        sa.Column("visibility", sa.String(32), nullable=False, server_default="all_committee"),
        sa.Column("status", sa.String(24), nullable=False, server_default="draft"),
        sa.Column(
            "author_user_id",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("published_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("version", sa.Integer(), nullable=False, server_default="1"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index(
        "ix_meeting_notes_project_created", "meeting_notes", ["project_id", "created_at"]
    )
    op.create_index(
        "ix_meeting_notes_project_type", "meeting_notes", ["project_id", "note_type", "status"]
    )

    op.create_table(
        "meeting_attendees",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "note_id",
            UUIDBinary(),
            sa.ForeignKey("meeting_notes.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "user_id",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("attendance_status", sa.String(24), nullable=False, server_default="present"),
    )
    op.create_index("ix_meeting_attendees_note", "meeting_attendees", ["note_id"])

    op.create_table(
        "meeting_note_sections",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "note_id",
            UUIDBinary(),
            sa.ForeignKey("meeting_notes.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "division_id",
            UUIDBinary(),
            sa.ForeignKey("divisions.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column(
            "section_type", sa.String(32), nullable=False, server_default="division_discussion"
        ),
        sa.Column("title", sa.String(200), nullable=False),
        sa.Column("content", sa.Text(), nullable=False),
        sa.Column("sort_order", sa.Integer(), nullable=False, server_default="0"),
    )
    op.create_index(
        "ix_meeting_sections_note_div", "meeting_note_sections", ["note_id", "division_id"]
    )

    op.create_table(
        "meeting_decisions",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "note_id",
            UUIDBinary(),
            sa.ForeignKey("meeting_notes.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("decision_number", sa.Integer(), nullable=False),
        sa.Column("content", sa.Text(), nullable=False),
        sa.Column(
            "division_id",
            UUIDBinary(),
            sa.ForeignKey("divisions.id", ondelete="SET NULL"),
            nullable=True,
        ),
    )
    op.create_index(
        "ix_meeting_decisions_note", "meeting_decisions", ["note_id", "decision_number"]
    )

    op.create_table(
        "meeting_action_items",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "note_id",
            UUIDBinary(),
            sa.ForeignKey("meeting_notes.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("description", sa.String(255), nullable=False),
        sa.Column(
            "division_id",
            UUIDBinary(),
            sa.ForeignKey("divisions.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column(
            "pic_user_id",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("due_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column(
            "task_id",
            UUIDBinary(),
            sa.ForeignKey("tasks.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("has_drift", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index(
        "ix_meeting_action_items_note_div", "meeting_action_items", ["note_id", "division_id"]
    )

    op.create_table(
        "rundown_sessions",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("title", sa.String(200), nullable=False),
        sa.Column("category", sa.String(32), nullable=False, server_default="other"),
        sa.Column("sort_order", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("planned_start_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("planned_end_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("planned_duration_sec", sa.Integer(), nullable=False),
        sa.Column("public_notes", sa.Text(), nullable=True),
        sa.Column("core_committee_notes", sa.Text(), nullable=True),
        sa.Column(
            "leader_attendance_required", sa.Boolean(), nullable=False, server_default=sa.false()
        ),
        sa.Column("actual_start_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("actual_end_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("delta_sec", sa.Integer(), nullable=True),
        sa.Column("status", sa.String(24), nullable=False, server_default="scheduled"),
        sa.Column("version", sa.Integer(), nullable=False, server_default="1"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index(
        "ix_rundown_sessions_project_start", "rundown_sessions", ["project_id", "planned_start_at"]
    )
    op.create_index(
        "ix_rundown_sessions_project_status", "rundown_sessions", ["project_id", "status"]
    )

    op.create_table(
        "session_responsibilities",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "session_id",
            UUIDBinary(),
            sa.ForeignKey("rundown_sessions.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "division_id",
            UUIDBinary(),
            sa.ForeignKey("divisions.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "pic_user_id",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column("requirement_label", sa.String(120), nullable=False),
    )
    op.create_index("ix_session_resp_session", "session_responsibilities", ["session_id"])

    op.create_table(
        "session_readiness",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "session_id",
            UUIDBinary(),
            sa.ForeignKey("rundown_sessions.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "division_id",
            UUIDBinary(),
            sa.ForeignKey("divisions.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("is_ready", sa.Boolean(), nullable=False, server_default=sa.false()),
        sa.Column("notes", sa.Text(), nullable=True),
        sa.Column(
            "updated_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False),
        sa.UniqueConstraint("session_id", "division_id", name="uq_session_readiness_session_div"),
    )

    op.create_table(
        "schedule_change_logs",
        sa.Column("id", UUIDBinary(), primary_key=True, nullable=False),
        sa.Column(
            "project_id",
            UUIDBinary(),
            sa.ForeignKey("projects.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "session_id",
            UUIDBinary(),
            sa.ForeignKey("rundown_sessions.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("old_start_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("new_start_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("old_end_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("new_end_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("shift_sec", sa.Integer(), nullable=False),
        sa.Column("reason", sa.String(255), nullable=False),
        sa.Column(
            "changed_by",
            UUIDBinary(),
            sa.ForeignKey("users.id", ondelete="RESTRICT"),
            nullable=False,
        ),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
    )
    op.create_index(
        "ix_schedule_logs_project_created", "schedule_change_logs", ["project_id", "created_at"]
    )


def downgrade() -> None:
    op.drop_table("schedule_change_logs")
    op.drop_table("session_readiness")
    op.drop_table("session_responsibilities")
    op.drop_table("rundown_sessions")
    op.drop_table("meeting_action_items")
    op.drop_table("meeting_decisions")
    op.drop_table("meeting_note_sections")
    op.drop_table("meeting_attendees")
    op.drop_table("meeting_notes")
    op.drop_table("division_deliverables")
    op.drop_table("task_change_logs")
    op.drop_table("task_dependencies")
    op.drop_table("task_requests")
    op.drop_table("task_reminders")
    op.drop_table("task_checklist_items")
    op.drop_table("task_assignments")
    op.drop_table("tasks")
