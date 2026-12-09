from enum import StrEnum


class ProjectRole(StrEnum):
    """Four primary per-project roles (README.md §6.1 & REQUIREMENT.md §3)."""

    PROJECT_LEADER = "project_leader"
    FIELD_COORDINATOR = "field_coordinator"
    DIVISION_COORDINATOR = "division_coordinator"
    DIVISION_MEMBER = "division_member"


class FunctionTag(StrEnum):
    """Fixed division function tags for cross-event evaluation (README.md §8.5)."""

    ACARA = "acara"
    SEKRETARIAT = "sekretariat"
    KEUANGAN = "keuangan"
    LOGISTIK = "logistik"
    PUBDOK = "pubdok"
    KEAMANAN = "keamanan"
    MEDIS = "medis"
    PRODUKSI = "produksi"
    LAINNYA = "lainnya"


class ModuleKey(StrEnum):
    """Dynamic capability modules assignable to divisions (README.md §8.3)."""

    TASK_CHECKLIST = "task_checklist"
    DOCUMENTS_LETTERS = "documents_letters"
    FINANCE_RAB = "finance_rab"
    BLUEPRINT_2D = "blueprint_2d"
    LOGISTICS_INVENTORY = "logistics_inventory"
    RUNDOWN_COORDINATION = "rundown_coordination"
    MEDICAL_P3K = "medical_p3k"
    SECURITY_EMERGENCY = "security_emergency"
    PUBDOK = "pubdok"
    COMMUNICATION = "communication"


class Permission(StrEnum):
    """Server-enforced permissions (SECURITY.md §4.2)."""

    PROJECT_READ = "project.read"
    PROJECT_MANAGE = "project.manage"
    DIVISION_MANAGE = "division.manage"
    MEMBER_READ = "member.read"
    MEMBER_MANAGE = "member.manage"
    INVITATION_CREATE_COORDINATOR = "invitation.create.coordinator"
    INVITATION_CREATE_MEMBER = "invitation.create.member"
    INVITATION_READ = "invitation.read"
    SIMULATION_USE = "simulation.use"
    TASK_READ = "task.read"
    TASK_CREATE = "task.create"
    TASK_ASSIGN = "task.assign"
    MEETING_NOTE_READ = "meeting_note.read"
    MEETING_NOTE_WRITE = "meeting_note.write"
    DOCUMENT_APPROVE = "document.approve"
    FINANCE_READ = "finance.read"
    FINANCE_MANAGE = "finance.manage"
    FINANCE_APPROVE = "finance.approve"
    BLUEPRINT_EDIT = "blueprint.edit"
    BLUEPRINT_CONFIRM = "blueprint.confirm"
    LOGISTICS_MANAGE = "logistics.manage"
    RUNDOWN_OPERATE = "rundown.operate"
    INCIDENT_READ_RESTRICTED = "incident.read.restricted"
    INCIDENT_MANAGE = "incident.manage"
    CHAT_READ = "chat.read"
    CHAT_SEND = "chat.send"
    AI_QUERY = "ai.query"


ROLE_BASE_PERMISSIONS: dict[ProjectRole, frozenset[Permission]] = {
    ProjectRole.PROJECT_LEADER: frozenset(
        {
            Permission.PROJECT_READ,
            Permission.PROJECT_MANAGE,
            Permission.DIVISION_MANAGE,
            Permission.MEMBER_READ,
            Permission.MEMBER_MANAGE,
            Permission.INVITATION_CREATE_COORDINATOR,
            Permission.INVITATION_CREATE_MEMBER,
            Permission.INVITATION_READ,
            Permission.SIMULATION_USE,
            Permission.TASK_READ,
            Permission.TASK_CREATE,
            Permission.TASK_ASSIGN,
            Permission.MEETING_NOTE_READ,
            Permission.MEETING_NOTE_WRITE,
            Permission.DOCUMENT_APPROVE,
            Permission.FINANCE_READ,
            Permission.FINANCE_APPROVE,
            Permission.RUNDOWN_OPERATE,
            Permission.INCIDENT_READ_RESTRICTED,
            Permission.CHAT_READ,
            Permission.CHAT_SEND,
            Permission.AI_QUERY,
        }
    ),
    ProjectRole.FIELD_COORDINATOR: frozenset(
        {
            Permission.PROJECT_READ,
            Permission.MEMBER_READ,
            Permission.TASK_READ,
            Permission.MEETING_NOTE_READ,
            Permission.RUNDOWN_OPERATE,
            Permission.INCIDENT_READ_RESTRICTED,
            Permission.CHAT_READ,
            Permission.CHAT_SEND,
            Permission.AI_QUERY,
        }
    ),
    ProjectRole.DIVISION_COORDINATOR: frozenset(
        {
            Permission.PROJECT_READ,
            Permission.MEMBER_READ,
            Permission.INVITATION_CREATE_MEMBER,
            Permission.INVITATION_READ,
            Permission.TASK_READ,
            Permission.TASK_CREATE,
            Permission.TASK_ASSIGN,
            Permission.MEETING_NOTE_READ,
            Permission.MEETING_NOTE_WRITE,
            Permission.CHAT_READ,
            Permission.CHAT_SEND,
            Permission.AI_QUERY,
        }
    ),
    ProjectRole.DIVISION_MEMBER: frozenset(
        {
            Permission.PROJECT_READ,
            Permission.MEMBER_READ,
            Permission.TASK_READ,
            Permission.TASK_CREATE,
            Permission.MEETING_NOTE_READ,
            Permission.MEETING_NOTE_WRITE,
            Permission.CHAT_READ,
            Permission.CHAT_SEND,
            Permission.AI_QUERY,
        }
    ),
}

MODULE_PERMISSIONS: dict[ModuleKey, frozenset[Permission]] = {
    ModuleKey.FINANCE_RAB: frozenset({Permission.FINANCE_READ, Permission.FINANCE_MANAGE}),
    ModuleKey.BLUEPRINT_2D: frozenset({Permission.BLUEPRINT_EDIT, Permission.BLUEPRINT_CONFIRM}),
    ModuleKey.LOGISTICS_INVENTORY: frozenset({Permission.LOGISTICS_MANAGE}),
    ModuleKey.SECURITY_EMERGENCY: frozenset(
        {Permission.INCIDENT_READ_RESTRICTED, Permission.INCIDENT_MANAGE}
    ),
}


def resolve_permissions(
    role: ProjectRole,
    enabled_modules: set[ModuleKey] | None = None,
) -> set[Permission]:
    perms = set(ROLE_BASE_PERMISSIONS.get(role, frozenset()))
    if enabled_modules:
        for mod in enabled_modules:
            perms.update(MODULE_PERMISSIONS.get(mod, frozenset()))
    return perms
