"""Idempotent database seeder for AIEM (All In Event Management).

Populates 4 core committee accounts (Reynaldo, Argo, Bekhyun, Hafiz) along with
valid, realistic multi-project event data across all operational modules:
projects, divisions, capability modules, tasks, deliverables, rundown sessions,
budget/RAB, finance transactions, reimbursements, chat rooms/messages,
documents/letters, pubdok requests, shot-list, publication schedule, and invitations.

Run via:
    python -m app.db.seed
    python -m app.db.seed --reset   # Clean and re-seed fresh data
"""

from __future__ import annotations

import asyncio
import sys
import uuid
from datetime import UTC, datetime, timedelta
from decimal import Decimal

from sqlalchemy import func, select, text
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.core.permissions import ModuleKey, ProjectRole
from app.core.security import hash_opaque_token, hash_password
from app.db.base import Base
from app.db.session import dispose_db, get_session_factory, init_db
from app.modules.auth.models import User
from app.modules.chat.models import ChatMessage, ChatRoom, ChatRoomMember
from app.modules.divisions.models import Division, DivisionModule
from app.modules.documents.models import DocumentRequest, ProjectDocument
from app.modules.finance.models import Budget, BudgetItem, FinanceTransaction, Reimbursement
from app.modules.invitations.models import Invitation
from app.modules.projects.models import Project, ProjectMember
from app.modules.pubdok.models import PublicationLink, PubdokRequest, ShotListItem
from app.modules.rundown.models import RundownSession, SessionReadiness
from app.modules.tasks.models import DivisionDeliverable, Task, TaskAssignment, TaskRequest

# Default password for all seeded accounts
DEMO_PASSWORD = "aiem2026"
ADMIN_PASSWORD = "adminaiem2026"

# Deterministic UUID namespace so re-running the seeder is 100% idempotent
NS = uuid.UUID("a1e02026-0000-4000-8000-000000000002")


def _uid(key: str) -> uuid.UUID:
    return uuid.uuid5(NS, key)


async def _ensure_tables() -> None:
    """Ensure schema exists on fresh databases."""
    from app.db import models as _  # noqa: F401
    from app.db import session as db_session

    assert db_session._engine is not None
    async with db_session._engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)


async def _truncate_all_tables() -> None:
    """Clear all application tables (keeping alembic_version intact) for clean re-seeding."""
    from app.db import models as _  # noqa: F401
    from app.db import session as db_session

    assert db_session._engine is not None
    url = str(db_session._engine.url)
    async with db_session._engine.begin() as conn:
        if url.startswith("mysql"):
            await conn.execute(text("SET FOREIGN_KEY_CHECKS = 0"))
            for table in reversed(Base.metadata.sorted_tables):
                await conn.execute(text(f"TRUNCATE TABLE `{table.name}`"))
            await conn.execute(text("SET FOREIGN_KEY_CHECKS = 1"))
        else:
            for table in reversed(Base.metadata.sorted_tables):
                await conn.execute(table.delete())


async def seed_database(db: AsyncSession, *, force: bool = False) -> bool:
    """Seed realistic multi-user data with Reynaldo, Argo, Bekhyun, and Hafiz.

    Returns True if seeding was performed, False if data already exists.
    """
    existing_users = await db.scalar(select(func.count(User.id)))
    if existing_users and existing_users > 0 and not force:
        return False

    now = datetime.now(UTC)
    pw_hash = hash_password(DEMO_PASSWORD)

    # ------------------------------------------------------------------
    # 1. Core 4 Committee Accounts + 1 Super Admin Account
    # ------------------------------------------------------------------
    admin_user = User(
        id=_uid("user:admin"),
        email="admin@aiem.app",
        full_name="Administrator AIEM",
        username="admin",
        password_hash=hash_password(ADMIN_PASSWORD),
        is_active=True,
    )
    db.add(admin_user)

    user_specs = [
        ("reynaldo", "reynaldo@aiem.app", "Reynaldo", "reynaldo"),
        ("argo", "argo@aiem.app", "Muhamad Argo Iman", "argo"),
        ("bekhyun", "bekhyun@aiem.app", "Bekhyun", "bekhyun"),
        ("hafiz", "hafiz@aiem.app", "Hafiz Fayadh Ahmad", "hafiz"),
    ]

    users: dict[str, User] = {}
    for key, email, full_name, username in user_specs:
        existing = await db.scalar(select(User).where(User.email == email))
        if existing is not None:
            users[key] = existing
            continue
        user = User(
            id=_uid(f"user:{key}"),
            email=email,
            full_name=full_name,
            username=username,
            password_hash=pw_hash,
            is_active=True,
        )
        db.add(user)
        users[key] = user

    await db.flush()

    semnas_id = _uid("project:semnas-2026")
    existing_project = await db.scalar(select(Project).where(Project.id == semnas_id))
    if existing_project is not None:
        await db.commit()
        return False

    # ------------------------------------------------------------------
    # 2. Projects (2 Active, 1 Archived)
    # ------------------------------------------------------------------
    proj_semnas = Project(
        id=semnas_id,
        name="Seminar Nasional Ilmu Komputer 2026",
        description=(
            "Seminar teknologi AI & pameran karya mahasiswa Ilmu Komputer tingkat fakultas "
            "dengan 400+ peserta dan 3 narasumber industri."
        ),
        event_date=now + timedelta(days=14),
        location_text="Aula Gedung G, Kampus UNJ",
        template_key="seminar",
        status="active",
        created_by=users["reynaldo"].id,
    )
    proj_pkkmb = Project(
        id=_uid("project:pkkmb-2026"),
        name="PKKMB Fakultas MIPA 2026",
        description=(
            "Pengenalan kehidupan kampus untuk 900 mahasiswa baru selama dua hari penuh "
            "dengan rangkaian sidang senat, pengenalan prodi, dan expo UKM."
        ),
        event_date=now + timedelta(days=38),
        location_text="Lapangan & Auditorium Fakultas MIPA",
        template_key="pkkmb",
        status="active",
        created_by=users["argo"].id,
    )
    proj_workshop = Project(
        id=_uid("project:workshop-2025"),
        name="Workshop Mobile Development 2025",
        description="Pelatihan intensif pengembangan aplikasi Flutter untuk mahasiswa baru.",
        event_date=now - timedelta(days=45),
        location_text="Lab Komputer Gedung A",
        template_key="seminar",
        status="archived",
        created_by=users["reynaldo"].id,
        archived_at=now - timedelta(days=30),
    )
    db.add_all([proj_semnas, proj_pkkmb, proj_workshop])
    await db.flush()

    # ------------------------------------------------------------------
    # 3. Divisions & Enabled Modules
    # ------------------------------------------------------------------
    def _add_division(
        project: Project,
        key: str,
        name: str,
        tags: list[str],
        modules: list[ModuleKey],
    ) -> Division:
        div = Division(
            id=_uid(f"div:{project.id}:{key}"),
            project_id=project.id,
            name=name,
            function_tags=tags,
            status="active",
        )
        db.add(div)
        for mod in modules:
            db.add(
                DivisionModule(
                    id=_uid(f"divmod:{project.id}:{key}:{mod.value}"),
                    project_id=project.id,
                    division_id=div.id,
                    module_key=mod.value,
                    is_enabled=True,
                )
            )
        return div

    # Semnas 2026 Divisions
    div_inti = _add_division(
        proj_semnas,
        "inti",
        "Inti & Operasional Lapangan",
        ["inti", "keamanan"],
        [
            ModuleKey.TASK_CHECKLIST,
            ModuleKey.DOCUMENTS_LETTERS,
            ModuleKey.RUNDOWN_COORDINATION,
            ModuleKey.SECURITY_EMERGENCY,
            ModuleKey.COMMUNICATION,
        ],
    )
    div_keuangan = _add_division(
        proj_semnas,
        "keuangan",
        "Bendahara & Sekretariat",
        ["keuangan", "sekretariat"],
        [
            ModuleKey.TASK_CHECKLIST,
            ModuleKey.FINANCE_RAB,
            ModuleKey.DOCUMENTS_LETTERS,
            ModuleKey.COMMUNICATION,
        ],
    )
    div_acara = _add_division(
        proj_semnas,
        "acara",
        "Acara & Stage",
        ["acara", "produksi"],
        [
            ModuleKey.TASK_CHECKLIST,
            ModuleKey.RUNDOWN_COORDINATION,
            ModuleKey.BLUEPRINT_2D,
            ModuleKey.FINANCE_RAB,
            ModuleKey.COMMUNICATION,
        ],
    )
    div_logpub = _add_division(
        proj_semnas,
        "logpub",
        "Logistik, Pubdok & Medis",
        ["logistik", "pubdok", "medis", "keamanan"],
        [
            ModuleKey.TASK_CHECKLIST,
            ModuleKey.LOGISTICS_INVENTORY,
            ModuleKey.PUBDOK,
            ModuleKey.MEDICAL_P3K,
            ModuleKey.SECURITY_EMERGENCY,
            ModuleKey.FINANCE_RAB,
            ModuleKey.COMMUNICATION,
        ],
    )

    # PKKMB 2026 Divisions
    div_pk_inti = _add_division(
        proj_pkkmb,
        "inti",
        "Inti Kepanitiaan",
        ["inti"],
        [
            ModuleKey.TASK_CHECKLIST,
            ModuleKey.DOCUMENTS_LETTERS,
            ModuleKey.RUNDOWN_COORDINATION,
            ModuleKey.COMMUNICATION,
        ],
    )
    div_pk_pubdok = _add_division(
        proj_pkkmb,
        "pubdok",
        "Publikasi & Dokumentasi",
        ["pubdok"],
        [
            ModuleKey.TASK_CHECKLIST,
            ModuleKey.PUBDOK,
            ModuleKey.COMMUNICATION,
        ],
    )
    div_pk_bendahara = _add_division(
        proj_pkkmb,
        "bendahara",
        "Bendahara",
        ["keuangan"],
        [
            ModuleKey.TASK_CHECKLIST,
            ModuleKey.FINANCE_RAB,
            ModuleKey.COMMUNICATION,
        ],
    )

    # Workshop 2025 (Archived) Division
    div_ws_inti = _add_division(
        proj_workshop,
        "inti",
        "Inti & Operasional",
        ["inti"],
        [
            ModuleKey.TASK_CHECKLIST,
            ModuleKey.DOCUMENTS_LETTERS,
            ModuleKey.RUNDOWN_COORDINATION,
        ],
    )
    await db.flush()

    # ------------------------------------------------------------------
    # 4. Project Memberships (Multi-role per project across 4 accounts)
    # ------------------------------------------------------------------
    memberships = [
        # Semnas 2026:
        # - Reynaldo = Ketua Pelaksana (Full access)
        # - Argo = Koordinator Lapangan / Koorlap (Live rundown, cross-division progress)
        # - Bekhyun = Koordinator Bendahara & Sekretariat (Finance RAB, Reimburse, Letters)
        # - Hafiz = Koordinator Logistik, Pubdok & Medis (Pubdok, Shot-list, Inventory)
        (proj_semnas, users["reynaldo"], ProjectRole.PROJECT_LEADER, div_inti),
        (proj_semnas, users["argo"], ProjectRole.FIELD_COORDINATOR, div_acara),
        (proj_semnas, users["bekhyun"], ProjectRole.DIVISION_COORDINATOR, div_keuangan),
        (proj_semnas, users["hafiz"], ProjectRole.DIVISION_COORDINATOR, div_logpub),
        # PKKMB 2026 (Different roles per project to demonstrate multi-project RBAC!):
        # - Argo = Ketua Pelaksana
        # - Bekhyun = Koordinator Bendahara
        # - Hafiz = Koordinator Pubdok
        # - Reynaldo = Anggota Divisi Pubdok
        (proj_pkkmb, users["argo"], ProjectRole.PROJECT_LEADER, div_pk_inti),
        (proj_pkkmb, users["bekhyun"], ProjectRole.DIVISION_COORDINATOR, div_pk_bendahara),
        (proj_pkkmb, users["hafiz"], ProjectRole.DIVISION_COORDINATOR, div_pk_pubdok),
        (proj_pkkmb, users["reynaldo"], ProjectRole.DIVISION_MEMBER, div_pk_pubdok),
        # Workshop 2025 (Archived):
        (proj_workshop, users["reynaldo"], ProjectRole.PROJECT_LEADER, div_ws_inti),
        (proj_workshop, users["argo"], ProjectRole.FIELD_COORDINATOR, div_ws_inti),
        (proj_workshop, users["bekhyun"], ProjectRole.DIVISION_COORDINATOR, div_ws_inti),
        (proj_workshop, users["hafiz"], ProjectRole.DIVISION_MEMBER, div_ws_inti),
    ]
    for proj, usr, role, div in memberships:
        db.add(
            ProjectMember(
                id=_uid(f"member:{proj.id}:{usr.id}"),
                project_id=proj.id,
                user_id=usr.id,
                role=role.value,
                division_id=div.id,
                status="active",
            )
        )
    await db.flush()

    # ------------------------------------------------------------------
    # 5. Tasks, Assignments, Cross-Division Requests & Key Deliverables
    # ------------------------------------------------------------------
    task_specs = [
        (
            "t1",
            proj_semnas,
            div_inti,
            "Finalisasi susunan panitia dan pembagian modul divisi",
            "done",
            "medium",
            -2,
            users["reynaldo"],
            "manual",
        ),
        (
            "t2",
            proj_semnas,
            div_inti,
            "Pengesahan dokumen tata tertib peserta dan panitia",
            "in_progress",
            "high",
            2,
            users["reynaldo"],
            "meeting_action",
        ),
        (
            "t3",
            proj_semnas,
            div_inti,
            "Gladi bersih bersama seluruh koordinator di Aula Gedung G",
            "todo",
            "high",
            12,
            users["argo"],
            "manual",
        ),
        (
            "t4",
            proj_semnas,
            div_keuangan,
            "Publikasi catatan rapat perdana ke seluruh divisi",
            "done",
            "medium",
            -1,
            users["bekhyun"],
            "meeting_action",
        ),
        (
            "t5",
            proj_semnas,
            div_keuangan,
            "Susun surat undangan narasumber utama & konsolidasi RAB",
            "in_progress",
            "high",
            2,
            users["bekhyun"],
            "manual",
        ),
        (
            "t6",
            proj_semnas,
            div_keuangan,
            "Rekap pemasukan sponsor tahap 1 & verifikasi nota",
            "todo",
            "medium",
            6,
            users["bekhyun"],
            "manual",
        ),
        (
            "t7",
            proj_semnas,
            div_acara,
            "Susun rundown umum dan rundown panitia inti",
            "done",
            "high",
            -3,
            users["argo"],
            "meeting_action",
        ),
        (
            "t8",
            proj_semnas,
            div_acara,
            "Konfirmasi kehadiran dua narasumber utama",
            "waiting",
            "high",
            -1,
            users["argo"],
            "manual",
        ),
        (
            "t9",
            proj_semnas,
            div_logpub,
            "Konfirmasi peminjaman proyektor dan tata suara aula",
            "todo",
            "high",
            3,
            users["hafiz"],
            "meeting_action",
        ),
        (
            "t10",
            proj_semnas,
            div_logpub,
            "Buat shot-list dokumentasi per sesi & poster publikasi",
            "in_progress",
            "medium",
            5,
            users["hafiz"],
            "manual",
        ),
        (
            "t11",
            proj_semnas,
            div_logpub,
            "Siapkan dua mikrofon nirkabel cadangan untuk sesi Q&A",
            "requested",
            "medium",
            10,
            users["hafiz"],
            "division_request",
        ),
        (
            "t12",
            proj_pkkmb,
            div_pk_pubdok,
            "Desain twibbon PKKMB Fakultas MIPA versi final",
            "in_progress",
            "high",
            4,
            users["reynaldo"],
            "manual",
        ),
        (
            "t13",
            proj_pkkmb,
            div_pk_inti,
            "Finalisasi izin penggunaan lapangan utama Fakultas MIPA",
            "done",
            "high",
            -1,
            users["argo"],
            "manual",
        ),
        (
            "t14",
            proj_pkkmb,
            div_pk_bendahara,
            "Penyusunan RAB awal PKKMB 900 peserta",
            "in_progress",
            "high",
            7,
            users["bekhyun"],
            "manual",
        ),
    ]

    created_tasks: dict[str, Task] = {}
    for tkey, proj, div, title, tstatus, prio, due_days, assignee, src in task_specs:
        task = Task(
            id=_uid(f"task:{tkey}"),
            project_id=proj.id,
            division_id=div.id,
            title=title,
            priority=prio,
            status=tstatus,
            due_at=now + timedelta(days=due_days),
            source_type=src,
            created_by=users["reynaldo"].id if proj == proj_semnas else users["argo"].id,
            completed_at=now - timedelta(hours=12) if tstatus == "done" else None,
        )
        db.add(task)
        created_tasks[tkey] = task
        db.add(
            TaskAssignment(
                id=_uid(f"taskassign:{tkey}:{assignee.id}"),
                project_id=proj.id,
                task_id=task.id,
                user_id=assignee.id,
            )
        )

    db.add(
        TaskRequest(
            id=_uid("taskreq:mic"),
            project_id=proj_semnas.id,
            task_id=created_tasks["t11"].id,
            from_division_id=div_acara.id,
            to_division_id=div_logpub.id,
            requested_by=users["argo"].id,
            status="requested",
        )
    )

    deliverables = [
        (proj_semnas, div_inti, ModuleKey.RUNDOWN_COORDINATION.value, "SK Kepanitiaan disahkan", True),
        (proj_semnas, div_inti, ModuleKey.SECURITY_EMERGENCY.value, "Protokol darurat & jalur evakuasi", False),
        (proj_semnas, div_keuangan, ModuleKey.DOCUMENTS_LETTERS.value, "Surat izin peminjaman Aula Gedung G", True),
        (proj_semnas, div_keuangan, ModuleKey.FINANCE_RAB.value, "RAB konsolidasi disetujui Ketua", True),
        (proj_semnas, div_keuangan, ModuleKey.FINANCE_RAB.value, "Laporan pemasukan sponsor final", False),
        (proj_semnas, div_acara, ModuleKey.RUNDOWN_COORDINATION.value, "Rundown final & cue card MC", True),
        (proj_semnas, div_acara, ModuleKey.BLUEPRINT_2D.value, "Denah layout panggung & kursi Aula", False),
        (proj_semnas, div_logpub, ModuleKey.PUBDOK.value, "Poster utama & kit publikasi media sosial", False),
        (proj_semnas, div_logpub, ModuleKey.LOGISTICS_INVENTORY.value, "Checklist alat sound & proyektor", False),
    ]
    for idx, (proj, div, mod_key, title, fulfilled) in enumerate(deliverables):
        db.add(
            DivisionDeliverable(
                id=_uid(f"deliv:{idx}:{title}"),
                project_id=proj.id,
                division_id=div.id,
                module_key=mod_key,
                title=title,
                is_fulfilled=fulfilled,
                fulfilled_at=now - timedelta(days=1) if fulfilled else None,
                fulfilled_by=users["reynaldo"].id if fulfilled else None,
            )
        )

    # ------------------------------------------------------------------
    # 6. Rundown Sessions (Semnas 2026 — 08:00 WIB = 01:00 UTC)
    # ------------------------------------------------------------------
    event_day = (now + timedelta(days=14)).replace(hour=1, minute=0, second=0, microsecond=0)
    rundown_specs = [
        ("r1", "Registrasi Peserta & Coffee Break", "registration", 0, 60, "scheduled", False),
        ("r2", "Pembukaan & Sambutan Dekan FMIPA", "ceremony", 60, 30, "scheduled", True),
        ("r3", "Keynote Session: AI in Modern Engineering", "speaker", 90, 60, "scheduled", False),
        ("r4", "Panel Diskusi & Tanya Jawab", "speaker", 150, 45, "scheduled", False),
        ("r5", "Ishoma & Pameran Karya Mahasiswa", "break", 195, 60, "scheduled", False),
        ("r6", "Penutupan & Penyerahan Sertifikat", "ceremony", 255, 30, "scheduled", True),
    ]
    rundown_objs: dict[str, RundownSession] = {}
    for idx, (rkey, title, cat, offset_min, dur_min, rstatus, leader_req) in enumerate(rundown_specs):
        start_at = event_day + timedelta(minutes=offset_min)
        end_at = start_at + timedelta(minutes=dur_min)
        sess = RundownSession(
            id=_uid(f"rundown:{rkey}"),
            project_id=proj_semnas.id,
            title=title,
            category=cat,
            sort_order=idx,
            planned_start_at=start_at,
            planned_end_at=end_at,
            planned_duration_sec=dur_min * 60,
            public_notes="Pastikan peserta sudah melakukan scan QR kehadiran di meja registrasi.",
            core_committee_notes="Koorlap (Argo) standby di pintu utama 15 menit sebelum mulai.",
            leader_attendance_required=leader_req,
            status=rstatus,
        )
        db.add(sess)
        rundown_objs[rkey] = sess
        db.add(
            SessionReadiness(
                id=_uid(f"readiness:{rkey}"),
                project_id=proj_semnas.id,
                session_id=sess.id,
                division_id=div_acara.id,
                is_ready=idx < 3,
                notes="Siap jalan" if idx < 3 else "Menunggu konfirmasi mic cadangan dari Hafiz",
                updated_by=users["argo"].id,
            )
        )

    # ------------------------------------------------------------------
    # 7. Finance (Budget, RAB Items, Transactions, Reimbursement)
    # ------------------------------------------------------------------
    budget = Budget(
        id=_uid("budget:semnas-2026"),
        project_id=proj_semnas.id,
        title="RAB Utama Seminar Nasional Ilmu Komputer 2026",
        budget_cap=Decimal("18500000.00"),
        status="approved",
        approved_by=users["reynaldo"].id,
        approved_at=now - timedelta(days=2),
    )
    db.add(budget)
    await db.flush()

    rab_items = [
        ("bi1", div_acara, "Honorarium 3 Narasumber Industri", "acara", 3, Decimal("1500000.00"), "approved"),
        ("bi2", div_logpub, "Sewa Sound System & Lighting Aula", "logistik", 1, Decimal("3200000.00"), "approved"),
        ("bi3", div_logpub, "Cetak Backdrop, Banner & ID Card Panitia", "pubdok", 1, Decimal("1450000.00"), "approved"),
        ("bi4", div_keuangan, "Konsumsi Peserta & Narasumber (400 pax)", "konsumsi", 400, Decimal("18000.00"), "approved"),
        ("bi5", div_keuangan, "Cetak Sertifikat & ATK Registrasi", "administrasi", 1, Decimal("850000.00"), "draft"),
    ]
    created_bi: dict[str, BudgetItem] = {}
    for bkey, div, name, cat, qty, unit_price, bstatus in rab_items:
        bi = BudgetItem(
            id=_uid(f"bi:{bkey}"),
            project_id=proj_semnas.id,
            budget_id=budget.id,
            division_id=div.id,
            name=name,
            category=cat,
            quantity=qty,
            unit_price=unit_price,
            estimated_total=unit_price * qty,
            status=bstatus,
        )
        db.add(bi)
        created_bi[bkey] = bi

    db.add_all(
        [
            FinanceTransaction(
                id=_uid("tx:sponsor-1"),
                project_id=proj_semnas.id,
                tx_type="income",
                amount=Decimal("10000000.00"),
                description="Dana Sponsor Utama — PT Inovasi Nusantara",
                recorded_by=users["bekhyun"].id,
                occurred_at=now - timedelta(days=4),
            ),
            FinanceTransaction(
                id=_uid("tx:kas-hmj"),
                project_id=proj_semnas.id,
                tx_type="income",
                amount=Decimal("5000000.00"),
                description="Dana Kemahasiswaan Fakultas MIPA",
                recorded_by=users["bekhyun"].id,
                occurred_at=now - timedelta(days=3),
            ),
            FinanceTransaction(
                id=_uid("tx:dp-sound"),
                project_id=proj_semnas.id,
                budget_item_id=created_bi["bi2"].id,
                tx_type="expense",
                amount=Decimal("1600000.00"),
                description="DP 50% Sewa Sound System Aula",
                recorded_by=users["bekhyun"].id,
                occurred_at=now - timedelta(days=1),
            ),
        ]
    )

    db.add(
        Reimbursement(
            id=_uid("reimb:idcard"),
            project_id=proj_semnas.id,
            requester_user_id=users["hafiz"].id,
            requester_division_id=div_logpub.id,
            budget_item_id=created_bi["bi3"].id,
            title="Cetak Lanyard & Sampel ID Card Panitia",
            amount=Decimal("325000.00"),
            expense_date=now - timedelta(hours=18),
            requires_coordinator_approval=True,
            status="pending_coordinator",
        )
    )

    # ------------------------------------------------------------------
    # 8. Chat Rooms & Messages
    # ------------------------------------------------------------------
    room_general = ChatRoom(
        id=_uid("room:semnas:general"),
        project_id=proj_semnas.id,
        room_type="all_committee",
        name="Umum Panitia Semnas",
        created_by=users["reynaldo"].id,
    )
    room_coord = ChatRoom(
        id=_uid("room:semnas:coord"),
        project_id=proj_semnas.id,
        room_type="bph_coordinators",
        name="Koordinasi Inti & Koordinator",
        created_by=users["reynaldo"].id,
    )
    room_emergency = ChatRoom(
        id=_uid("room:semnas:emergency"),
        project_id=proj_semnas.id,
        room_type="emergency_broadcast",
        name="Siaran Darurat Semnas",
        created_by=users["reynaldo"].id,
    )
    room_direct = ChatRoom(
        id=_uid("room:semnas:direct"),
        project_id=proj_semnas.id,
        room_type="direct_coordinator",
        name="Direct Antar-Koordinator",
        created_by=users["reynaldo"].id,
    )
    div_rooms = [
        ChatRoom(
            id=_uid(f"room:semnas:div:{d.id}"),
            project_id=proj_semnas.id,
            room_type="division_internal",
            name=f"Internal {d.name}",
            division_id=d.id,
            created_by=users["reynaldo"].id,
        )
        for d in (div_inti, div_keuangan, div_acara, div_logpub)
    ]
    pk_rooms = [
        ChatRoom(
            id=_uid("room:pkkmb:general"),
            project_id=proj_pkkmb.id,
            room_type="all_committee",
            name="Forum Semua Panitia PKKMB",
            created_by=users["argo"].id,
        ),
        ChatRoom(
            id=_uid("room:pkkmb:coord"),
            project_id=proj_pkkmb.id,
            room_type="bph_coordinators",
            name="Room BPH & Koordinator PKKMB",
            created_by=users["argo"].id,
        ),
        ChatRoom(
            id=_uid("room:pkkmb:emergency"),
            project_id=proj_pkkmb.id,
            room_type="emergency_broadcast",
            name="Siaran Darurat PKKMB",
            created_by=users["argo"].id,
        ),
        ChatRoom(
            id=_uid("room:pkkmb:direct"),
            project_id=proj_pkkmb.id,
            room_type="direct_coordinator",
            name="Direct Antar-Koordinator PKKMB",
            created_by=users["argo"].id,
        ),
        *[
            ChatRoom(
                id=_uid(f"room:pkkmb:div:{d.id}"),
                project_id=proj_pkkmb.id,
                room_type="division_internal",
                name=f"Internal {d.name}",
                division_id=d.id,
                created_by=users["argo"].id,
            )
            for d in (div_pk_inti, div_pk_pubdok, div_pk_bendahara)
        ],
    ]
    db.add_all([room_general, room_coord, room_emergency, room_direct, *div_rooms, *pk_rooms])
    await db.flush()

    for usr_key in ["reynaldo", "argo", "bekhyun", "hafiz"]:
        for r_obj, tag in [
            (room_general, "gen"),
            (room_coord, "coord"),
            (room_emergency, "emerg"),
            (room_direct, "direct"),
        ]:
            db.add(
                ChatRoomMember(
                    id=_uid(f"rm:{tag}:{usr_key}"),
                    room_id=r_obj.id,
                    user_id=users[usr_key].id,
                )
            )

    db.add_all(
        [
            ChatMessage(
                id=_uid("msg:1"),
                project_id=proj_semnas.id,
                room_id=room_general.id,
                sender_user_id=users["reynaldo"].id,
                content="Halo tim! H-14 menuju Semnas Ilmu Komputer 2026. Pastikan seluruh checklist divisi ter-update ya.",
                created_at=now - timedelta(hours=5),
            ),
            ChatMessage(
                id=_uid("msg:2"),
                project_id=proj_semnas.id,
                room_id=room_general.id,
                sender_user_id=users["argo"].id,
                content="Rundown utama sudah final, tinggal konfirmasi 2 narasumber dan mic cadangan dari Hafiz.",
                created_at=now - timedelta(hours=3),
            ),
            ChatMessage(
                id=_uid("msg:3"),
                project_id=proj_semnas.id,
                room_id=room_general.id,
                sender_user_id=users["bekhyun"].id,
                content="Dana sponsor tahap 1 (Rp10 juta) sudah masuk kas. Silakan ajukan RAB & reimburse lewat aplikasi.",
                created_at=now - timedelta(hours=2),
            ),
            ChatMessage(
                id=_uid("msg:4"),
                project_id=proj_semnas.id,
                room_id=room_general.id,
                sender_user_id=users["hafiz"].id,
                content="Siap! Poster utama sedang finalisasi, sampel ID card sudah diajukan reimburse ke Bekhyun.",
                created_at=now - timedelta(hours=1),
            ),
        ]
    )

    # ------------------------------------------------------------------
    # 9. Documents (dengan berkas fisik asli di local_storage agar bisa diunduh),
    #    Letters, Pubdok Assets & Invitations
    # ------------------------------------------------------------------
    from pathlib import Path as _Path

    _storage_root = _Path(get_settings().STORAGE_LOCAL_ROOT).resolve()
    _seed_dir = _storage_root / "seed"
    _seed_dir.mkdir(parents=True, exist_ok=True)
    (_seed_dir / "proposal_semnas_2026.pdf").write_bytes(
        b"%PDF-1.4\n1 0 obj<<>>endobj\ntrailer<<>>\n%%EOF\n"
    )
    (_seed_dir / "rab_semnas_v2.csv").write_text(
        "Pos Anggaran,Divisi,Qty,Harga Satuan,Total\n"
        "Honorarium 3 Narasumber,Acara & Stage,3,1500000,4500000\n"
        "Sewa Sound System & Lighting,Logistik & Pubdok,1,3200000,3200000\n"
        "Konsumsi 400 pax,Bendahara & Sekretariat,400,18000,7200000\n",
        encoding="utf-8",
    )
    (_seed_dir / "denah_aula_semnas.svg").write_text(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 800 480">'
        '<rect width="800" height="480" fill="#F6F8FF" stroke="#102E66" stroke-width="4"/>'
        '<rect x="520" y="60" width="220" height="120" rx="12" fill="#245BCE"/>'
        '<text x="630" y="128" fill="#FFFFFF" font-size="20" text-anchor="middle">Panggung Utama</text>'
        '<rect x="160" y="60" width="280" height="280" rx="12" fill="#EBF1FF" stroke="#3979E8" stroke-width="2"/>'
        '<text x="300" y="205" fill="#102E66" font-size="20" text-anchor="middle">Area Kursi Peserta</text>'
        '<text x="40" y="245" fill="#2257B6" font-size="16">Pintu Masuk</text>'
        "</svg>",
        encoding="utf-8",
    )

    db.add_all(
        [
            ProjectDocument(
                id=_uid("doc:proposal"),
                project_id=proj_semnas.id,
                division_id=div_keuangan.id,
                category="proposal",
                title="Proposal Resmi Seminar Nasional Ilmu Komputer 2026",
                visibility="all_committee",
                file_key="seed/proposal_semnas_2026.pdf",
                uploaded_by=users["bekhyun"].id,
                internal_stamp_code="AIEM-2026-001",
            ),
            ProjectDocument(
                id=_uid("doc:rab"),
                project_id=proj_semnas.id,
                division_id=div_keuangan.id,
                category="finance",
                title="Rekap RAB Konsolidasi & Arus Kas v2",
                visibility="coordinator_up",
                file_key="seed/rab_semnas_v2.csv",
                uploaded_by=users["bekhyun"].id,
            ),
            ProjectDocument(
                id=_uid("doc:blueprint-aula"),
                project_id=proj_semnas.id,
                division_id=div_acara.id,
                category="blueprint",
                title="Denah Layout Aula Gedung G Semnas 2026.svg",
                visibility="all_committee",
                file_key="seed/denah_aula_semnas.svg",
                uploaded_by=users["argo"].id,
            ),
            ProjectDocument(
                id=_uid("doc:pkkmb-proposal"),
                project_id=proj_pkkmb.id,
                division_id=div_pk_inti.id,
                category="proposal",
                title="Proposal Induk PKKMB Fakultas MIPA 2026",
                visibility="all_committee",
                file_key="seed/proposal_semnas_2026.pdf",
                uploaded_by=users["argo"].id,
                internal_stamp_code="AIEM-PKKMB-001",
            ),
            DocumentRequest(
                id=_uid("letter:narasumber"),
                project_id=proj_semnas.id,
                requester_user_id=users["argo"].id,
                requester_division_id=div_acara.id,
                letter_type="undangan",
                title="Surat Undangan Narasumber Keynote — Dr. Hendra Wijaya",
                notes="Mohon cantumkan jadwal sesi pukul 09.30 WIB di Aula Gedung G.",
                status="drafted",
            ),
            PubdokRequest(
                id=_uid("pubdok:poster"),
                project_id=proj_semnas.id,
                requester_user_id=users["argo"].id,
                requester_division_id=div_acara.id,
                asset_type="poster",
                title="Poster Utama Open Registration Instagram & LinkedIn",
                description="Format 4:5 dan 9:16 dengan palet warna resmi AIEM.",
                due_at=now + timedelta(days=4),
                status="in_progress",
            ),
            PubdokRequest(
                id=_uid("pubdok:sertifikat"),
                project_id=proj_semnas.id,
                requester_user_id=users["bekhyun"].id,
                requester_division_id=div_keuangan.id,
                asset_type="certificate",
                title="Template E-Sertifikat Peserta & Narasumber",
                description="Landscape A4 dengan ruang nomor sertifikat & tanda tangan digital.",
                due_at=now + timedelta(days=9),
                status="requested",
            ),
            ShotListItem(
                id=_uid("shot:keynote"),
                project_id=proj_semnas.id,
                rundown_session_id=rundown_objs["r3"].id,
                moment_title="Foto Keynote Speaker di Panggung Utama + Audience Wide Shot",
                shot_type="photo",
                is_captured=False,
            ),
            ShotListItem(
                id=_uid("shot:opening"),
                project_id=proj_semnas.id,
                rundown_session_id=rundown_objs["r2"].id,
                moment_title="Sambutan Dekan FMIPA & Ketua Pelaksana (Reynaldo)",
                shot_type="photo",
                is_captured=False,
            ),
            PublicationLink(
                id=_uid("publink:ig-teaser"),
                project_id=proj_semnas.id,
                title="Teaser Resmi Seminar Nasional Ilmu Komputer 2026",
                platform="instagram",
                scheduled_at=now + timedelta(days=3),
                post_url="https://instagram.com/aiem.semnas2026/teaser",
                status="published",
                created_by=users["hafiz"].id,
            ),
            Invitation(
                id=_uid("inv:acara"),
                project_id=proj_semnas.id,
                token_hash=hash_opaque_token("AIEM-KOOR-ACARA-2026"),
                target_role=ProjectRole.DIVISION_COORDINATOR.value,
                division_id=div_acara.id,
                created_by=users["reynaldo"].id,
                expires_at=now + timedelta(days=14),
            ),
        ]
    )

    await db.commit()
    return True


async def main() -> None:
    reset = "--reset" in sys.argv
    cfg = get_settings()
    init_db(cfg)
    try:
        await _ensure_tables()
        if reset:
            await _truncate_all_tables()
        factory = get_session_factory()
        async with factory() as session:
            seeded = await seed_database(session, force=reset)
            if seeded:
                print(
                    "AIEM MySQL database seeded successfully with accounts: "
                    "reynaldo@aiem.app, argo@aiem.app, bekhyun@aiem.app, hafiz@aiem.app "
                    f"(password: {DEMO_PASSWORD})"
                )
            else:
                print("AIEM database already contains seeded data (pass --reset to re-seed).")
    finally:
        await dispose_db()


if __name__ == "__main__":
    asyncio.run(main())
