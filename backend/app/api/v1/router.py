from fastapi import APIRouter

from app.api.v1.ws import router as ws_router
from app.core.config import get_settings
from app.core.schemas import ok
from app.modules.admin.router import router as admin_router
from app.modules.ai.router import router as ai_router
from app.modules.audit.router import router as audit_exports_router
from app.modules.auth.router import router as auth_router
from app.modules.blueprint.router import router as blueprint_router
from app.modules.chat.router import router as chat_router
from app.modules.divisions.router import router as divisions_router
from app.modules.documents.router import router as documents_router
from app.modules.evaluations.router import router as evaluations_router
from app.modules.files.router import router as files_router
from app.modules.finance.router import router as finance_router
from app.modules.invitations.router import project_router as project_invitations_router
from app.modules.invitations.router import public_router as public_invitations_router
from app.modules.logistics.router import router as logistics_router
from app.modules.medical.router import router as medical_router
from app.modules.meeting_notes.router import router as meeting_notes_router
from app.modules.projects.router import router as projects_router
from app.modules.projects.router import templates_router
from app.modules.pubdok.router import router as pubdok_router
from app.modules.rundown.router import router as rundown_router
from app.modules.security_ops.router import router as security_ops_router
from app.modules.tasks.router import router as tasks_router

api_router = APIRouter(prefix="/api/v1")


@api_router.get("/info", tags=["System"])
async def api_info() -> dict[str, object]:
    settings = get_settings()
    return ok(
        {
            "name": settings.APP_NAME,
            "version": settings.APP_VERSION,
            "environment": settings.APP_ENV,
        }
    )


api_router.include_router(auth_router)
api_router.include_router(templates_router)
# Register evaluations_router before projects_router so /projects/from-previous matches first
api_router.include_router(evaluations_router)
api_router.include_router(projects_router)
api_router.include_router(divisions_router)
api_router.include_router(project_invitations_router)
api_router.include_router(public_invitations_router)
api_router.include_router(tasks_router)
api_router.include_router(meeting_notes_router)
api_router.include_router(rundown_router)
api_router.include_router(documents_router)
api_router.include_router(blueprint_router)
api_router.include_router(logistics_router)
api_router.include_router(finance_router)
api_router.include_router(pubdok_router)
api_router.include_router(medical_router)
api_router.include_router(security_ops_router)
api_router.include_router(chat_router)
api_router.include_router(files_router)
api_router.include_router(audit_exports_router)
api_router.include_router(ai_router)
api_router.include_router(admin_router)
api_router.include_router(ws_router)
