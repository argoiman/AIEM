"""Idempotent database seeder for AIEM (All In Event Management).

Populates realistic multi-user committee accounts, projects, divisions, modules,
tasks, deliverables, rundown sessions, budgets/finance, chat rooms/messages,
documents/letters, and pubdok assets so the app is ready out of the box.

Run via:
    python -m app.db.seed
"""

from __future__ import annotations

import asyncio
import uuid
from datetime import UTC, datetime, timedelta
from decimal import Decimal

from sqlalchemy import func, select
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
from app.modules.pubdok.models import PubdokRequest, ShotListItem
from app.modules.rundown.models import RundownSession, SessionReadiness
from app.modules.tasks.models import DivisionDeliverable, Task, TaskAssignment, TaskRequest

# Default password for all seeded demo accounts
DEMO_PASSWORD = "aiem2026"

# Deterministic UUIDs so re-running the seeder is 100% idempotent
NS = uuid.UUID("a1e02026-0000-4000-8000-000000000001")


def _uid(key: str) -> uuid.UUID:
    return uuid.uuid5(NS, key)


async def _ensure_tables() -> None:
    """Ensure schema exists (helpful for fresh SQLite dev DBs)."""
    from app.db import models as _  # noqa: F401
    from app.db import session as db_session

    assert db_session._engine is not None
    async with db_session._engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)


async def seed_database(db: AsyncSession, *, force: bool = False) -> bool:
    """Seed realistic multi-user data. Returns True if seeding was performed."""
    existing_users = await db.scalar(select(func.count(User.id)))
    if existing_users and existing_users > 0 and not force:
        return False

    now = datetime.now(UTC)
    pw_hash = hash_password(DEMO_PASSWORD)

    # ------------------------------------------------------------------
    # 1. Multi-user committee accounts
    # ------------------------------------------------------------------
    user_specs = [
        ("argo", "argo.iman@aiem.app", "Muhamad Argo Iman", "argoiman"),
        ("raka", "raka.pratama@aiem.app", "Raka Pratama", "rakapratama"),
        ("tari", "tari.rahmawati@aiem.app", "Tari Rahmawati", "tarirahma"),
        ("salsa", "salsa.nadia@aiem.app", "Salsa Nadia", "salsanadia"),
        ("nabila", "nabila.putri@aiem.app", "Nabila Putri", "nabilaputri"),
        ("dimas", "dimas.pratama@aiem.app", "Dimas Pratama", "dimaspratama"),
        ("hafiz", "hafiz.fayadh@aiem.app", "Hafiz Fayadh Ahmad", "hafizfayadh"),
        ("fikri", "fikri.ramadhan@aiem.app", "Fikri Ramadhan", "fikriramadhan"),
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

    # Check if main project already exists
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
        created_by=users["argo"].id,
    )
    proj_pkkmb = Project(
        id=_uid("project:pkkmb-2026"),
        name="PKKMB Fakultas MIPA 2026",
        description=(
            "Pengenalan kehidupan kampus untuk 900 mahasiswa baru selama dua hari penuh."
        ),
        event_date=now + timedelta(days=38),
        location_text="Lapangan & Auditorium Fakultas MIPA",
        template_key="pkkmb",
        status="active",
        created_by=users["raka"].id,
    )
    proj_workshop = Project(
        id=_uid("project:workshop-2025"),
        name="Workshop Mobile Development 2025",
        description="Pelatihan intensif pengembangan aplikasi Flutter untuk mahasiswa baru.",
        event_date=now - timedelta(days=45),
        location_text="Lab Komputer Gedung A",
        template_key="seminar",
        status="archived",
        created_by=users["argo"].id,
        archived_at=now - timedelta(days=30),
    )
    db.add_all([proj_semnas, proj_pkkmb, proj_workshop])
    await db.flush()

    # ------------------------------------------------------------------
    # 3. Divisions & Modules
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

    # Semnas divisions
    div_inti = _add_division(
        proj_semnas,
        "inti",
        "Inti & Operasional Lapangan",
        ["inti"],
        [
            ModuleKey.TASK_CHECKLIST,
            ModuleKey.DOCUMENTS_LETTERS,
            ModuleKey.RUNDOWN_COORDINATION,
            ModuleKey.SECURITY_EMERGENCY,
            ModuleKey.COMMUNICATION,
        ],
    )
    div_sekre = _add_division(
        proj_semnas,
        "sekre",
        "Sekretaris & Administrasi",
        ["sekretariat"],
        [
            ModuleKey.TASK_CHECKLIST,
            ModuleKey.DOCUMENTS_LETTERS,
            ModuleKey.COMMUNICATION,
        ],
    )
    div_bendahara = _add_division(
        proj_semnas,
        "bendahara",
        "Bendahara",
        ["keuangan"],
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
        "Logistik, Pubdok & Keamanan",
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

    # PKKMB divisions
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
    div_pk_acara = _add_division(
        proj_pkkmb,
        "acara",
        "Acara",
        ["acara"],
        [
            ModuleKey.TASK_CHECKLIST,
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

    # Workshop archived division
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
    # 4. Multi-User Project Memberships (Different roles per project!)
    # ------------------------------------------------------------------
    memberships = [
        # Semnas 2026
        (proj_semnas, users["argo"], ProjectRole.PROJECT_LEADER, div_inti),
        (proj_semnas, users["raka"], ProjectRole.FIELD_COORDINATOR, div_inti),
        (proj_semnas, users["nabila"], ProjectRole.DIVISION_COORDINATOR, div_sekre),
        (proj_semnas, users["tari"], ProjectRole.DIVISION_COORDINATOR, div_bendahara),
        (proj_semnas, users["dimas"], ProjectRole.DIVISION_COORDINATOR, div_acara),
        (proj_semnas, users["hafiz"], ProjectRole.DIVISION_COORDINATOR, div_logpub),
        (proj_semnas, users["salsa"], ProjectRole.DIVISION_MEMBER, div_logpub),
        (proj_semnas, users["fikri"], ProjectRole.DIVISION_MEMBER, div_acara),
        # PKKMB 2026 (Raka is Ketua, Salsa is Koordinator Pubdok, Argo is Anggota!)
        (proj_pkkmb, users["raka"], ProjectRole.PROJECT_LEADER, div_pk_inti),
        (proj_pkkmb, users["dimas"], ProjectRole.DIVISION_COORDINATOR, div_pk_acara),
        (proj_pkkmb, users["salsa"], ProjectRole.DIVISION_COORDINATOR, div_pk_pubdok),
        (proj_pkkmb, users["argo"], ProjectRole.DIVISION_MEMBER, div_pk_pubdok),
        (proj_pkkmb, users["tari"], ProjectRole.DIVISION_COORDINATOR, div_pk_bendahara),
        # Workshop 2025 (Archived)
        (proj_workshop, users["argo"], ProjectRole.PROJECT_LEADER, div_ws_inti),
        (proj_workshop, users["raka"], ProjectRole.FIELD_COORDINATOR, div_ws_inti),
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
    # 5. Tasks, Assignments & Key Deliverables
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
            users["argo"],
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
            users["argo"],
            "meeting_action",
        ),
        (
            "t3",
            proj_semnas,
            div_inti,
            "Gladi bersih bersama seluruh koordinator",
            "todo",
            "high",
            12,
            users["raka"],
            "manual",
        ),
        (
            "t4",
            proj_semnas,
            div_sekre,
            "Publikasi catatan rapat perdana ke seluruh divisi",
            "done",
            "medium",
            -1,
            users["nabila"],
            "meeting_action",
        ),
        (
            "t5",
            proj_semnas,
            div_sekre,
            "Susun surat undangan narasumber utama",
            "in_progress",
            "high",
            3,
            users["nabila"],
            "manual",
        ),
        (
            "t6",
            proj_semnas,
            div_bendahara,
            "Konsolidasi RAB awal dari usulan tiap divisi",
            "in_progress",
            "high",
            1,
            users["tari"],
            "manual",
        ),
        (
            "t7",
            proj_semnas,
            div_bendahara,
            "Rekap pemasukan sponsor tahap 1",
            "todo",
            "medium",
            6,
            users["tari"],
            "manual",
        ),
        (
            "t8",
            proj_semnas,
            div_acara,
            "Susun rundown umum dan rundown panitia inti",
            "done",
            "high",
            -3,
            users["dimas"],
            "meeting_action",
        ),
        (
            "t9",
            proj_semnas,
            div_acara,
            "Konfirmasi kehadiran dua narasumber utama",
            "waiting",
            "high",
            -1,
            users["fikri"],
            "manual",
        ),
        (
            "t10",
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
            "t11",
            proj_semnas,
            div_logpub,
            "Buat shot-list dokumentasi per sesi",
            "in_progress",
            "medium",
            5,
            users["salsa"],
            "manual",
        ),
        (
            "t12",
            proj_semnas,
            div_logpub,
            "Siapkan dua mikrofon nirkabel cadangan",
            "requested",
            "medium",
            10,
            users["hafiz"],
            "division_request",
        ),
        (
            "t13",
            proj_pkkmb,
            div_pk_pubdok,
            "Desain twibbon PKKMB Fakultas MIPA versi final",
            "in_progress",
            "high",
            4,
            users["argo"],
            "manual",
        ),
        (
            "t14",
            proj_pkkmb,
            div_pk_inti,
            "Finalisasi izin penggunaan lapangan utama",
            "done",
            "high",
            -1,
            users["raka"],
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
            created_by=users["argo"].id if proj == proj_semnas else users["raka"].id,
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
            task_id=created_tasks["t12"].id,
            from_division_id=div_acara.id,
            to_division_id=div_logpub.id,
            requested_by=users["dimas"].id,
            status="requested",
        )
    )

    deliverables = [
        (proj_semnas, div_inti, ModuleKey.RUNDOWN_COORDINATION.value, "SK Kepanitiaan disahkan", True),
        (proj_semnas, div_inti, ModuleKey.SECURITY_EMERGENCY.value, "Protokol darurat & jalur evakuasi", False),
        (proj_semnas, div_sekre, ModuleKey.DOCUMENTS_LETTERS.value, "Surat izin peminjaman Aula Gedung G", True),
        (proj_semnas, div_bendahara, ModuleKey.FINANCE_RAB.value, "RAB konsolidasi disetujui Ketua", True),
        (proj_semnas, div_bendahara, ModuleKey.FINANCE_RAB.value, "Laporan pemasukan sponsor final", False),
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
                fulfilled_by=users["argo"].id if fulfilled else None,
            )
        )

    # ------------------------------------------------------------------
    # 6. Rundown Sessions (Semnas 2026)
    # ------------------------------------------------------------------
    event_day = (now + timedelta(days=14)).replace(hour=8, minute=0, second=0, microsecond=0)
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
            public_notes="Pastikan peserta sudah melakukan scan QR kehadiran.",
            core_committee_notes="Koorlap standby di pintu utama 15 menit sebelum mulai.",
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
                notes="Siap jalan" if idx < 3 else "Menunggu konfirmasi mic cadangan",
                updated_by=users["dimas"].id,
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
        approved_by=users["argo"].id,
        approved_at=now - timedelta(days=2),
    )
    db.add(budget)
    await db.flush()

    rab_items = [
        ("bi1", div_acara, "Honorarium 3 Narasumber Industri", "acara", 3, Decimal("1500000.00"), "approved"),
        ("bi2", div_logpub, "Sewa Sound System & Lighting Aula", "logistik", 1, Decimal("3200000.00"), "approved"),
        ("bi3", div_logpub, "Cetak Backdrop, Banner & ID Card Panitia", "pubdok", 1, Decimal("1450000.00"), "approved"),
        ("bi4", div_sekre, "Konsumsi Peserta & Narasumber (400 pax)", "konsumsi", 400, Decimal("18000.00"), "approved"),
        ("bi5", div_sekre, "Cetak Sertifikat & ATK Registrasi", "administrasi", 1, Decimal("850000.00"), "draft"),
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
                recorded_by=users["tari"].id,
                occurred_at=now - timedelta(days=4),
            ),
            FinanceTransaction(
                id=_uid("tx:kas-hmj"),
                project_id=proj_semnas.id,
                tx_type="income",
                amount=Decimal("5000000.00"),
                description="Dana Kemahasiswaan Fakultas MIPA",
                recorded_by=users["tari"].id,
                occurred_at=now - timedelta(days=3),
            ),
            FinanceTransaction(
                id=_uid("tx:dp-sound"),
                project_id=proj_semnas.id,
                budget_item_id=created_bi["bi2"].id,
                tx_type="expense",
                amount=Decimal("1600000.00"),
                description="DP 50% Sewa Sound System Aula",
                recorded_by=users["tari"].id,
                occurred_at=now - timedelta(days=1),
            ),
        ]
    )

    db.add(
        Reimbursement(
            id=_uid("reimb:idcard"),
            project_id=proj_semnas.id,
            requester_user_id=users["salsa"].id,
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
        room_type="general",
        name="Umum Panitia Semnas",
        created_by=users["argo"].id,
    )
    room_coord = ChatRoom(
        id=_uid("room:semnas:coord"),
        project_id=proj_semnas.id,
        room_type="coordinator",
        name="Koordinasi Inti & Koordinator",
        created_by=users["argo"].id,
    )
    db.add_all([room_general, room_coord])
    await db.flush()

    for usr_key in ["argo", "raka", "nabila", "tari", "dimas", "hafiz", "salsa", "fikri"]:
        db.add(
            ChatRoomMember(
                id=_uid(f"rm:gen:{usr_key}"),
                room_id=room_general.id,
                user_id=users[usr_key].id,
            )
        )
    for usr_key in ["argo", "raka", "nabila", "tari", "dimas", "hafiz"]:
        db.add(
            ChatRoomMember(
                id=_uid(f"rm:coord:{usr_key}"),
                room_id=room_coord.id,
                user_id=users[usr_key].id,
            )
        )

    db.add_all(
        [
            ChatMessage(
                id=_uid("msg:1"),
                project_id=proj_semnas.id,
                room_id=room_general.id,
                sender_user_id=users["argo"].id,
                content="Halo tim! H-14 menuju Semnas Ilmu Komputer 2026. Pastikan seluruh checklist divisi ter-update ya.",
                created_at=now - timedelta(hours=5),
            ),
            ChatMessage(
                id=_uid("msg:2"),
                project_id=proj_semnas.id,
                room_id=room_general.id,
                sender_user_id=users["dimas"].id,
                content="Rundown utama sudah final, tinggal konfirmasi 2 narasumber dan mic cadangan dari Logistik.",
                created_at=now - timedelta(hours=3),
            ),
            ChatMessage(
                id=_uid("msg:3"),
                project_id=proj_semnas.id,
                room_id=room_general.id,
                sender_user_id=users["tari"].id,
                content="Dana sponsor tahap 1 (Rp10 juta) sudah masuk kas. Silakan ajukan RAB & reimburse lewat aplikasi.",
                created_at=now - timedelta(hours=1),
            ),
        ]
    )

    # ------------------------------------------------------------------
    # 9. Documents, Letters & Pubdok Assets
    # ------------------------------------------------------------------
    db.add_all(
        [
            ProjectDocument(
                id=_uid("doc:proposal"),
                project_id=proj_semnas.id,
                division_id=div_sekre.id,
                category="proposal",
                title="Proposal Resmi Seminar Nasional Ilmu Komputer 2026",
                visibility="all_committee",
                file_key="seed/proposal_semnas_2026.pdf",
                uploaded_by=users["nabila"].id,
                internal_stamp_code="AIEM-2026-001",
            ),
            ProjectDocument(
                id=_uid("doc:rab"),
                project_id=proj_semnas.id,
                division_id=div_bendahara.id,
                category="finance",
                title="Rekap RAB Konsolidasi & Arus Kas v2",
                visibility="coordinators",
                file_key="seed/rab_semnas_v2.xlsx",
                uploaded_by=users["tari"].id,
            ),
            DocumentRequest(
                id=_uid("letter:narasumber"),
                project_id=proj_semnas.id,
                requester_user_id=users["dimas"].id,
                requester_division_id=div_acara.id,
                letter_type="undangan",
                title="Surat Undangan Narasumber Keynote — Dr. Hendra Wijaya",
                notes="Mohon cantumkan jadwal sesi pukul 09.30 WIB di Aula Gedung G.",
                status="drafted",
            ),
            PubdokRequest(
                id=_uid("pubdok:poster"),
                project_id=proj_semnas.id,
                requester_user_id=users["dimas"].id,
                requester_division_id=div_acara.id,
                asset_type="poster",
                title="Poster Utama Open Registration Instagram & LinkedIn",
                description="Format 4:5 dan 9:16 dengan palet warna resmi AIEM.",
                due_at=now + timedelta(days=4),
                status="in_progress",
            ),
            ShotListItem(
                id=_uid("shot:keynote"),
                project_id=proj_semnas.id,
                rundown_session_id=rundown_objs["r3"].id,
                moment_title="Foto Keynote Speaker di Panggung Utama + Audience Wide Shot",
                shot_type="photo",
                is_captured=False,
            ),
            Invitation(
                id=_uid("inv:acara"),
                project_id=proj_semnas.id,
                token_hash=hash_opaque_token("AIEM-KOOR-ACARA-2026"),
                target_role=ProjectRole.DIVISION_COORDINATOR.value,
                division_id=div_acara.id,
                created_by=users["argo"].id,
                expires_at=now + timedelta(days=14),
            ),
        ]
    )

    await db.commit()
    return True


async def main() -> None:
    cfg = get_settings()
    init_db(cfg)
    try:
        await _ensure_tables()
        factory = get_session_factory()
        async with factory() as session:
            seeded = await seed_database(session)
            if seeded:
                print("AIEM database seeded successfully with multi-user accounts and event data!")
            else:
                print("AIEM database already contains seeded data (skipped).")
    finally:
        await dispose_db()


if __name__ == "__main__":
    asyncio.run(main())
