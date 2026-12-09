import uuid

from fastapi import APIRouter, Depends, Request, Response, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import AuthenticatedPrincipal, get_current_principal
from app.core.schemas import ok
from app.db.session import get_db
from app.modules.auth import service
from app.modules.auth.schemas import (
    GoogleAuthRequest,
    LoginRequest,
    RefreshRequest,
    RegisterRequest,
    SessionOut,
    UserOut,
)

router = APIRouter(prefix="/auth", tags=["Authentication"])


def _client_meta(request: Request) -> tuple[str | None, str | None]:
    ua = request.headers.get("User-Agent")
    ip = request.client.host if request.client else None
    return ua, ip


@router.post("/register", status_code=status.HTTP_201_CREATED)
async def register(
    body: RegisterRequest,
    request: Request,
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    ua, ip = _client_meta(request)
    result = await service.register_user(
        db,
        email=str(body.email),
        password=body.password,
        full_name=body.full_name,
        username=body.username,
        user_agent=ua,
        ip_address=ip,
    )
    return ok(result.model_dump(mode="json"))


@router.post("/login")
async def login(
    body: LoginRequest,
    request: Request,
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    ua, ip = _client_meta(request)
    result = await service.login_user(
        db,
        email=str(body.email),
        password=body.password,
        user_agent=ua,
        ip_address=ip,
    )
    return ok(result.model_dump(mode="json"))


@router.post("/google")
async def google_login(
    body: GoogleAuthRequest,
    request: Request,
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    ua, ip = _client_meta(request)
    result = await service.login_google(
        db,
        id_token=body.id_token,
        user_agent=ua,
        ip_address=ip,
    )
    return ok(result.model_dump(mode="json"))


@router.post("/refresh")
async def refresh(
    body: RefreshRequest,
    request: Request,
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    ua, ip = _client_meta(request)
    result = await service.refresh_session(
        db,
        refresh_token=body.refresh_token,
        user_agent=ua,
        ip_address=ip,
    )
    return ok(result.model_dump(mode="json"))


@router.post("/logout", status_code=status.HTTP_204_NO_CONTENT)
async def logout(
    principal: AuthenticatedPrincipal = Depends(get_current_principal),
    db: AsyncSession = Depends(get_db),
) -> Response:
    await service.logout_session(db, session_id=principal.session_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.get("/me")
async def me(
    principal: AuthenticatedPrincipal = Depends(get_current_principal),
) -> dict[str, object]:
    return ok(
        {
            "user": UserOut.model_validate(principal.user).model_dump(mode="json"),
            "session_id": str(principal.session_id),
        }
    )


@router.get("/sessions")
async def list_sessions(
    principal: AuthenticatedPrincipal = Depends(get_current_principal),
    db: AsyncSession = Depends(get_db),
) -> dict[str, object]:
    sessions = await service.list_user_sessions(db, user_id=principal.user.id)
    items = [
        SessionOut(
            id=s.id,
            user_agent=s.user_agent,
            ip_address=s.ip_address,
            expires_at=s.expires_at,
            created_at=s.created_at,
            is_current=(s.id == principal.session_id),
        ).model_dump(mode="json")
        for s in sessions
    ]
    return ok(items)


@router.delete("/sessions/{session_id}", status_code=status.HTTP_204_NO_CONTENT)
async def revoke_session(
    session_id: uuid.UUID,
    principal: AuthenticatedPrincipal = Depends(get_current_principal),
    db: AsyncSession = Depends(get_db),
) -> Response:
    await service.revoke_user_session(
        db,
        user_id=principal.user.id,
        target_session_id=session_id,
    )
    return Response(status_code=status.HTTP_204_NO_CONTENT)
