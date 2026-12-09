import uuid
from datetime import UTC, datetime, timedelta
from decimal import Decimal

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import AppError, ErrorCode
from app.core.permissions import ProjectRole
from app.modules.audit.service import record_audit
from app.modules.divisions.models import Division, DivisionModule
from app.modules.evaluations.models import ProjectEvaluation, ProjectLineage
from app.modules.finance.models import BudgetItem, FinanceTransaction
from app.modules.meeting_notes.models import MeetingActionItem, MeetingNote
from app.modules.projects.models import Project, ProjectMember
from app.modules.rundown.models import RundownSession
from app.modules.tasks.models import Task, TaskRequest


def _as_utc(dt: datetime) -> datetime:
    return dt if dt.tzinfo is not None else dt.replace(tzinfo=UTC)


async def compute_project_evaluation(
    db: AsyncSession,
    *,
    project_id: uuid.UUID,
    actor_user_id: uuid.UUID,
) -> ProjectEvaluation:
    """Index-Once deterministic evaluation snapshot (README.md §7.4).

    Metrics are aggregated per division function_tags (NEVER individual rankings).
    Generates deterministic rule-based findings so evaluation works 100% without AI.
    """
    divisions = (
        await db.scalars(select(Division).where(Division.project_id == project_id))
    ).all()
    div_tags = {d.id: list(d.function_tags or ["lainnya"]) for d in divisions}

    tasks = (
        await db.scalars(
            select(Task).where(Task.project_id == project_id, Task.status != "cancelled")
        )
    ).all()

    tag_stats: dict[str, dict[str, float]] = {}
    for t in tasks:
        tags = div_tags.get(t.division_id, ["lainnya"])
        for tag in tags:
            st = tag_stats.setdefault(
                tag, {"total": 0, "done": 0, "on_time": 0, "delay_days_sum": 0.0, "delayed": 0}
            )
            st["total"] += 1
            if t.status == "done":
                st["done"] += 1
                if t.due_at and t.completed_at:
                    elapsed = (_as_utc(t.completed_at) - _as_utc(t.due_at)).total_seconds()
                    diff_days = elapsed / 86400
                    if diff_days <= 0:
                        st["on_time"] += 1
                    else:
                        st["delayed"] += 1
                        st["delay_days_sum"] += diff_days
                else:
                    st["on_time"] += 1

    tasks_by_function: dict[str, dict[str, float]] = {}
    findings: list[str] = []
    for tag, st in tag_stats.items():
        on_time_pct = round((st["on_time"] / st["done"]) * 100.0, 2) if st["done"] > 0 else 0.0
        avg_delay = round(st["delay_days_sum"] / st["delayed"], 2) if st["delayed"] > 0 else 0.0
        tasks_by_function[tag] = {
            "total_tasks": int(st["total"]),
            "completed_tasks": int(st["done"]),
            "on_time_percent": on_time_pct,
            "avg_delay_days": avg_delay,
        }
        if avg_delay >= 1.0:
            findings.append(
                f"Fungsi '{tag}' rata-rata terlambat {avg_delay} hari pada event lalu. "
                "Pertimbangkan memajukan deadline."
            )

    # Inter-division task requests
    reqs = (
        await db.scalars(select(TaskRequest).where(TaskRequest.project_id == project_id))
    ).all()
    rejected_count = sum(1 for r in reqs if r.status == "rejected")
    resp_hours = [
        (_as_utc(r.responded_at) - _as_utc(r.created_at)).total_seconds() / 3600
        for r in reqs
        if r.responded_at is not None
    ]

    # Rundown metrics per session category
    sessions = (
        await db.scalars(select(RundownSession).where(RundownSession.project_id == project_id))
    ).all()
    cat_actuals: dict[str, list[int]] = {}
    cat_deltas: dict[str, list[int]] = {}
    total_delta_sec = 0
    for s in sessions:
        if s.status == "completed" and s.delta_sec is not None:
            total_delta_sec += s.delta_sec
            actual_sec = s.planned_duration_sec + s.delta_sec
            cat_actuals.setdefault(s.category, []).append(max(60, actual_sec))
            cat_deltas.setdefault(s.category, []).append(s.delta_sec)

    rundown_by_category: dict[str, dict[str, float]] = {}
    for cat, actual_list in cat_actuals.items():
        avg_actual_min = round((sum(actual_list) / len(actual_list)) / 60.0, 1)
        avg_delta_min = round((sum(cat_deltas[cat]) / len(cat_deltas[cat])) / 60.0, 1)
        rundown_by_category[cat] = {
            "avg_actual_minutes": avg_actual_min,
            "avg_delta_minutes": avg_delta_min,
        }
        if avg_delta_min >= 5.0:
            findings.append(
                f"Sesi kategori '{cat}' rata-rata molor {avg_delta_min} menit. "
                "Durasi sesi pada event berikutnya disarankan ditambah."
            )

    # Meeting notes & action items
    notes_count = len(
        (await db.scalars(select(MeetingNote).where(MeetingNote.project_id == project_id))).all()
    )
    action_items = (
        await db.scalars(
            select(MeetingActionItem).where(MeetingActionItem.project_id == project_id)
        )
    ).all()
    converted_actions = sum(1 for a in action_items if a.task_id is not None)

    # Finance realization vs RAB
    budget_items = (
        await db.scalars(select(BudgetItem).where(BudgetItem.project_id == project_id))
    ).all()
    txs = (
        await db.scalars(
            select(FinanceTransaction).where(
                FinanceTransaction.project_id == project_id,
                FinanceTransaction.tx_type == "expense",
            )
        )
    ).all()
    total_rab = sum((i.estimated_total for i in budget_items), Decimal("0.00"))
    total_expense = sum((t.amount for t in txs), Decimal("0.00"))

    if not findings:
        findings.append("Pelaksanaan event berjalan stabil berdasarkan data operasional proyek.")

    metrics = {
        "tasks_by_function": tasks_by_function,
        "coordination": {
            "total_requests": len(reqs),
            "rejected_percent": round((rejected_count / len(reqs)) * 100.0, 2) if reqs else 0.0,
            "avg_response_hours": (
                round(sum(resp_hours) / len(resp_hours), 2) if resp_hours else 0.0
            ),
        },
        "rundown": {
            "total_event_delta_sec": total_delta_sec,
            "by_category": rundown_by_category,
        },
        "meetings": {
            "total_notes": notes_count,
            "total_action_items": len(action_items),
            "converted_action_items": converted_actions,
        },
        "finance": {
            "total_rab_idr": f"{total_rab:.2f}",
            "total_expense_idr": f"{total_expense:.2f}",
        },
    }

    existing = await db.scalar(
        select(ProjectEvaluation).where(ProjectEvaluation.project_id == project_id)
    )
    if existing is None:
        ev = ProjectEvaluation(
            project_id=project_id,
            metrics_json=metrics,
            rule_based_findings_json=findings[:5],
            review_status="draft",
        )
        db.add(ev)
    else:
        existing.metrics_json = metrics
        existing.rule_based_findings_json = findings[:5]
        ev = existing

    record_audit(
        db,
        actor_user_id=actor_user_id,
        project_id=project_id,
        action="evaluation.compute",
        resource_type="project_evaluation",
        resource_id=project_id,
    )
    await db.commit()
    await db.refresh(ev)
    return ev


async def create_project_from_previous(
    db: AsyncSession,
    *,
    actor_user_id: uuid.UUID,
    source_project_id: uuid.UUID,
    new_name: str,
    new_event_date: datetime | None,
    copy_tasks: bool = True,
    copy_rundown: bool = True,
) -> Project:
    """Inherit structure, task templates (NO PIC/PII), and adjusted rundown (README.md §7.5)."""
    # Only Project Leader of source project can use it as lineage source
    source_membership = await db.scalar(
        select(ProjectMember).where(
            ProjectMember.project_id == source_project_id,
            ProjectMember.user_id == actor_user_id,
            ProjectMember.role == ProjectRole.PROJECT_LEADER.value,
            ProjectMember.status == "active",
        )
    )
    if source_membership is None:
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Hanya Ketua Pelaksana proyek lama yang dapat menyalin event tersebut.",
            status_code=403,
        )

    source_project = await db.get(Project, source_project_id)
    if source_project is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Proyek sumber tidak ditemukan.",
            status_code=404,
        )

    new_project = Project(
        name=new_name.strip(),
        description=source_project.description,
        event_date=new_event_date,
        location_text=source_project.location_text,
        template_key="from_previous",
        status="active",
        created_by=actor_user_id,
    )
    db.add(new_project)
    await db.flush()

    db.add(
        ProjectMember(
            project_id=new_project.id,
            user_id=actor_user_id,
            role=ProjectRole.PROJECT_LEADER.value,
            status="active",
        )
    )

    copied_components = ["divisions"]

    # 1. Copy active divisions + function_tags + enabled modules (NO members/PII!)
    src_divs = (
        await db.scalars(
            select(Division).where(
                Division.project_id == source_project_id,
                Division.status == "active",
            )
        )
    ).all()
    div_id_map: dict[uuid.UUID, uuid.UUID] = {}
    for sd in src_divs:
        nd = Division(
            project_id=new_project.id,
            name=sd.name,
            function_tags=list(sd.function_tags or []),
            status="active",
        )
        db.add(nd)
        await db.flush()
        div_id_map[sd.id] = nd.id

        src_mods = (
            await db.scalars(
                select(DivisionModule).where(
                    DivisionModule.division_id == sd.id,
                    DivisionModule.is_enabled.is_(True),
                )
            )
        ).all()
        for sm in src_mods:
            db.add(
                DivisionModule(
                    project_id=new_project.id,
                    division_id=nd.id,
                    module_key=sm.module_key,
                    is_enabled=True,
                )
            )

    # 2. Copy tasks as templates WITHOUT PICs; compute relative deadlines if event_date set
    if copy_tasks:
        copied_components.append("task_templates")
        src_tasks = (
            await db.scalars(
                select(Task).where(
                    Task.project_id == source_project_id,
                    Task.status != "cancelled",
                )
            )
        ).all()
        for st in src_tasks:
            mapped_div = div_id_map.get(st.division_id)
            if mapped_div is None:
                continue
            rel_days = st.relative_deadline_days
            if rel_days is None and source_project.event_date and st.due_at:
                rel_days = int(
                    (_as_utc(st.due_at) - _as_utc(source_project.event_date)).total_seconds()
                    // 86400
                )
            new_due = (
                _as_utc(new_event_date) + timedelta(days=rel_days)
                if new_event_date is not None and rel_days is not None
                else None
            )
            db.add(
                Task(
                    project_id=new_project.id,
                    division_id=mapped_div,
                    title=st.title,
                    description=st.description,
                    priority=st.priority,
                    status="todo",
                    due_at=new_due,
                    relative_deadline_days=rel_days,
                    source_type="template",
                    source_id=st.id,
                    created_by=actor_user_id,
                )
            )

    # 3. Copy rundown with durations adjusted by source evaluation category averages
    if copy_rundown:
        copied_components.append("rundown")
        src_eval = await db.scalar(
            select(ProjectEvaluation).where(ProjectEvaluation.project_id == source_project_id)
        )
        cat_avg_min: dict[str, float] = {}
        if src_eval and isinstance(src_eval.metrics_json, dict):
            by_cat = src_eval.metrics_json.get("rundown", {}).get("by_category", {})
            for cat, stats in by_cat.items():
                if isinstance(stats, dict) and "avg_actual_minutes" in stats:
                    cat_avg_min[cat] = float(stats["avg_actual_minutes"])

        src_sessions = (
            await db.scalars(
                select(RundownSession)
                .where(RundownSession.project_id == source_project_id)
                .order_by(RundownSession.planned_start_at.asc())
            )
        ).all()
        cursor_start = _as_utc(new_event_date) if new_event_date else datetime.now(UTC)
        for ss in src_sessions:
            dur_sec = (
                max(60, int(round(cat_avg_min[ss.category] * 60)))
                if ss.category in cat_avg_min
                else ss.planned_duration_sec
            )
            end_at = cursor_start + timedelta(seconds=dur_sec)
            db.add(
                RundownSession(
                    project_id=new_project.id,
                    title=ss.title,
                    category=ss.category,
                    sort_order=ss.sort_order,
                    planned_start_at=cursor_start,
                    planned_end_at=end_at,
                    planned_duration_sec=dur_sec,
                    public_notes=ss.public_notes,
                    core_committee_notes=ss.core_committee_notes,
                    leader_attendance_required=ss.leader_attendance_required,
                    status="scheduled",
                )
            )
            cursor_start = end_at

    db.add(
        ProjectLineage(
            project_id=new_project.id,
            source_project_id=source_project_id,
            copied_components_json=copied_components,
            created_by=actor_user_id,
        )
    )
    record_audit(
        db,
        actor_user_id=actor_user_id,
        project_id=new_project.id,
        action="project.create_from_previous",
        resource_type="project",
        resource_id=new_project.id,
        summary={"source_project_id": str(source_project_id), "copied": copied_components},
    )
    await db.commit()
    await db.refresh(new_project)
    return new_project
