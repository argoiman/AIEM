"""Central model registry so Alembic discovers all tables cleanly."""

from app.modules.ai.models import AIJob, AIUsageQuota
from app.modules.audit.models import AuditLog, Certificate, ProjectExport
from app.modules.auth.models import AuthSession, User
from app.modules.blueprint.models import BlueprintElement, BlueprintLayout
from app.modules.chat.models import ChatMessage, ChatRoom, ChatRoomMember
from app.modules.divisions.models import Division, DivisionModule, DivisionStructureLog
from app.modules.documents.models import DocumentRequest, DocumentVersion, ProjectDocument
from app.modules.evaluations.models import ProjectEvaluation, ProjectLineage
from app.modules.files.models import FileObject
from app.modules.finance.models import (
    Budget,
    BudgetItem,
    FinanceImportBatch,
    FinanceTransaction,
    Reimbursement,
)
from app.modules.invitations.models import Invitation
from app.modules.logistics.models import LogisticsCheckout, LogisticsItem
from app.modules.medical.models import MedicalStockMovement, MedicalSupply
from app.modules.meeting_notes.models import (
    MeetingActionItem,
    MeetingAttendee,
    MeetingDecision,
    MeetingNote,
    MeetingNoteSection,
)
from app.modules.projects.models import Project, ProjectMember
from app.modules.pubdok.models import PubdokRequest, PublicationLink, ShotListItem
from app.modules.rundown.models import (
    RundownSession,
    ScheduleChangeLog,
    SessionReadiness,
    SessionResponsibility,
)
from app.modules.security_ops.models import EmergencyBroadcast, IncidentReport, SecurityRule
from app.modules.tasks.models import (
    DivisionDeliverable,
    Task,
    TaskAssignment,
    TaskChangeLog,
    TaskChecklistItem,
    TaskDependency,
    TaskReminder,
    TaskRequest,
)

__all__ = [
    "AIJob",
    "AIUsageQuota",
    "AuditLog",
    "AuthSession",
    "BlueprintElement",
    "BlueprintLayout",
    "Budget",
    "BudgetItem",
    "Certificate",
    "ChatMessage",
    "ChatRoom",
    "ChatRoomMember",
    "Division",
    "DivisionDeliverable",
    "DivisionModule",
    "DivisionStructureLog",
    "DocumentRequest",
    "DocumentVersion",
    "EmergencyBroadcast",
    "FileObject",
    "FinanceImportBatch",
    "FinanceTransaction",
    "IncidentReport",
    "Invitation",
    "LogisticsCheckout",
    "LogisticsItem",
    "MedicalStockMovement",
    "MedicalSupply",
    "MeetingActionItem",
    "MeetingAttendee",
    "MeetingDecision",
    "MeetingNote",
    "MeetingNoteSection",
    "Project",
    "ProjectDocument",
    "ProjectEvaluation",
    "ProjectExport",
    "ProjectLineage",
    "ProjectMember",
    "PubdokRequest",
    "PublicationLink",
    "Reimbursement",
    "RundownSession",
    "ScheduleChangeLog",
    "SecurityRule",
    "SessionReadiness",
    "SessionResponsibility",
    "ShotListItem",
    "Task",
    "TaskAssignment",
    "TaskChangeLog",
    "TaskChecklistItem",
    "TaskDependency",
    "TaskReminder",
    "TaskRequest",
    "User",
]
