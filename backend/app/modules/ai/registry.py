from dataclasses import dataclass

from app.core.permissions import ModuleKey, Permission


@dataclass(frozen=True)
class AIOperationPolicy:
    key: str
    primary_provider: str
    fallback_provider: str
    expect_json: bool
    requires_human_review: bool
    required_permission: Permission
    daily_limit_per_user: int
    timeout_seconds: int = 45
    required_module: ModuleKey | None = None


# Strict Operation Registry v1.1 (NO meeting.transcribe / meeting.minutes_draft)
OPERATION_REGISTRY: dict[str, AIOperationPolicy] = {
    "assistant.project_qa": AIOperationPolicy(
        key="assistant.project_qa",
        primary_provider="groq",
        fallback_provider="gemini",
        expect_json=False,
        requires_human_review=False,
        required_permission=Permission.AI_QUERY,
        daily_limit_per_user=20,
        timeout_seconds=30,
    ),
    "blueprint.generate": AIOperationPolicy(
        key="blueprint.generate",
        primary_provider="jev_ai",
        fallback_provider="openrouter",
        expect_json=True,
        requires_human_review=True,
        required_permission=Permission.BLUEPRINT_EDIT,
        daily_limit_per_user=15,
        timeout_seconds=45,
    ),
    "finance.budget_suggestion": AIOperationPolicy(
        key="finance.budget_suggestion",
        primary_provider="jev_ai",
        fallback_provider="openrouter",
        expect_json=True,
        requires_human_review=True,
        required_permission=Permission.FINANCE_MANAGE,
        daily_limit_per_user=10,
        timeout_seconds=45,
    ),
    "medical.first_aid_suggestion": AIOperationPolicy(
        key="medical.first_aid_suggestion",
        primary_provider="jev_ai",
        fallback_provider="openrouter",
        expect_json=True,
        requires_human_review=True,
        required_permission=Permission.AI_QUERY,
        daily_limit_per_user=10,
        timeout_seconds=45,
        required_module=ModuleKey.MEDICAL_P3K,
    ),
    "pubdok.copy_draft": AIOperationPolicy(
        key="pubdok.copy_draft",
        primary_provider="groq",
        fallback_provider="gemini",
        expect_json=False,
        requires_human_review=True,
        required_permission=Permission.AI_QUERY,
        daily_limit_per_user=15,
        timeout_seconds=30,
        required_module=ModuleKey.PUBDOK,
    ),
    "project.evaluation_narrative": AIOperationPolicy(
        key="project.evaluation_narrative",
        primary_provider="groq",
        fallback_provider="gemini",
        expect_json=False,
        requires_human_review=True,
        required_permission=Permission.PROJECT_MANAGE,
        daily_limit_per_user=3,
        timeout_seconds=45,
    ),
    "project.closing_summary": AIOperationPolicy(
        key="project.closing_summary",
        primary_provider="groq",
        fallback_provider="gemini",
        expect_json=False,
        requires_human_review=True,
        required_permission=Permission.PROJECT_MANAGE,
        daily_limit_per_user=3,
        timeout_seconds=45,
    ),
    "tasks.generate_plan": AIOperationPolicy(
        key="tasks.generate_plan",
        primary_provider="groq",
        fallback_provider="openrouter",
        expect_json=True,
        requires_human_review=True,
        required_permission=Permission.PROJECT_MANAGE,
        daily_limit_per_user=15,
        timeout_seconds=45,
    ),
    "rundown.generate_plan": AIOperationPolicy(
        key="rundown.generate_plan",
        primary_provider="groq",
        fallback_provider="openrouter",
        expect_json=True,
        requires_human_review=True,
        required_permission=Permission.RUNDOWN_OPERATE,
        daily_limit_per_user=15,
        timeout_seconds=45,
    ),
    "letters.generate_draft": AIOperationPolicy(
        key="letters.generate_draft",
        primary_provider="groq",
        fallback_provider="openrouter",
        expect_json=True,
        requires_human_review=True,
        required_permission=Permission.AI_QUERY,
        daily_limit_per_user=20,
        timeout_seconds=45,
    ),
}
