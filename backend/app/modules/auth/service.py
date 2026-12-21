import uuid
from datetime import UTC, datetime, timedelta

from sqlalchemy import select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings, get_settings
from app.core.errors import AppError, ErrorCode
from app.core.security import (
    create_access_token,
    generate_opaque_token,
    hash_opaque_token,
    hash_password,
    verify_google_id_token,
    verify_password,
)
from app.modules.auth.models import AuthSession, User
from app.modules.auth.schemas import AuthTokenResponse, UserOut


def _as_utc(dt: datetime) -> datetime:
    return dt if dt.tzinfo is not None else dt.replace(tzinfo=UTC)


async def _issue_session_tokens(
    db: AsyncSession,
    *,
    user: User,
    settings: Settings,
    token_family_id: uuid.UUID | None = None,
    user_agent: str | None = None,
    ip_address: str | None = None,
) -> AuthTokenResponse:
    raw_refresh = generate_opaque_token(48)
    now = datetime.now(UTC)
    session = AuthSession(
        user_id=user.id,
        token_family_id=token_family_id or uuid.uuid4(),
        refresh_token_hash=hash_opaque_token(raw_refresh),
        user_agent=(user_agent or "")[:255] or None,
        ip_address=(ip_address or "")[:64] or None,
        expires_at=now + timedelta(days=settings.REFRESH_TOKEN_TTL_DAYS),
    )
    db.add(session)
    await db.flush()

    access_token, expires_in = create_access_token(
        user_id=user.id,
        session_id=session.id,
        settings=settings,
    )
    return AuthTokenResponse(
        access_token=access_token,
        refresh_token=raw_refresh,
        expires_in=expires_in,
        user=UserOut.model_validate(user),
    )


async def register_user(
    db: AsyncSession,
    *,
    email: str,
    password: str,
    full_name: str,
    username: str | None = None,
    user_agent: str | None = None,
    ip_address: str | None = None,
    settings: Settings | None = None,
) -> AuthTokenResponse:
    cfg = settings or get_settings()
    normalized_email = email.strip().lower()
    existing = await db.scalar(select(User).where(User.email == normalized_email))
    if existing is not None:
        raise AppError(
            code=ErrorCode.INVALID_STATE_TRANSITION,
            message="Email sudah terdaftar.",
            status_code=409,
        )

    if username:
        existing_un = await db.scalar(select(User).where(User.username == username.strip()))
        if existing_un is not None:
            raise AppError(
                code=ErrorCode.INVALID_STATE_TRANSITION,
                message="Username sudah digunakan.",
                status_code=409,
            )

    user = User(
        email=normalized_email,
        full_name=full_name.strip(),
        username=username.strip() if username else None,
        password_hash=hash_password(password),
    )
    db.add(user)
    await db.flush()

    result = await _issue_session_tokens(
        db,
        user=user,
        settings=cfg,
        user_agent=user_agent,
        ip_address=ip_address,
    )
    await db.commit()
    return result


async def login_user(
    db: AsyncSession,
    *,
    email: str,
    password: str,
    user_agent: str | None = None,
    ip_address: str | None = None,
    settings: Settings | None = None,
) -> AuthTokenResponse:
    cfg = settings or get_settings()
    normalized_email = email.strip().lower()
    user = await db.scalar(select(User).where(User.email == normalized_email))
    if (
        user is None
        or not user.is_active
        or not user.password_hash
        or not verify_password(password, user.password_hash)
    ):
        raise AppError(
            code=ErrorCode.AUTHENTICATION_REQUIRED,
            message="Email atau kata sandi tidak valid.",
            status_code=401,
        )

    result = await _issue_session_tokens(
        db,
        user=user,
        settings=cfg,
        user_agent=user_agent,
        ip_address=ip_address,
    )
    await db.commit()
    return result


async def login_google(
    db: AsyncSession,
    *,
    id_token: str,
    user_agent: str | None = None,
    ip_address: str | None = None,
    settings: Settings | None = None,
) -> AuthTokenResponse:
    cfg = settings or get_settings()
    claims = await verify_google_id_token(id_token, settings=cfg)

    user = await db.scalar(select(User).where(User.google_sub == claims["sub"]))
    if user is None:
        user = await db.scalar(select(User).where(User.email == claims["email"]))
        if user is None:
            user = User(
                email=claims["email"],
                full_name=claims["full_name"],
                avatar_url=claims["avatar_url"] or None,
                google_sub=claims["sub"],
            )
            db.add(user)
            await db.flush()
        else:
            user.google_sub = claims["sub"]
            if not user.avatar_url and claims["avatar_url"]:
                user.avatar_url = claims["avatar_url"]

    if not user.is_active:
        raise AppError(
            code=ErrorCode.PERMISSION_DENIED,
            message="Akun tidak aktif.",
            status_code=403,
        )

    result = await _issue_session_tokens(
        db,
        user=user,
        settings=cfg,
        user_agent=user_agent,
        ip_address=ip_address,
    )
    await db.commit()
    return result


async def refresh_session(
    db: AsyncSession,
    *,
    refresh_token: str,
    user_agent: str | None = None,
    ip_address: str | None = None,
    settings: Settings | None = None,
) -> AuthTokenResponse:
    """Rotate refresh token and revoke entire token family on reuse detection."""
    cfg = settings or get_settings()
    token_hash = hash_opaque_token(refresh_token)
    session = await db.scalar(
        select(AuthSession).where(AuthSession.refresh_token_hash == token_hash)
    )
    if session is None:
        raise AppError(
            code=ErrorCode.AUTHENTICATION_REQUIRED,
            message="Refresh token tidak valid.",
            status_code=401,
        )

    now = datetime.now(UTC)

    # Reuse detection: token was already rotated or revoked -> revoke entire family!
    if session.rotated_at is not None or session.revoked_at is not None:
        await db.execute(
            update(AuthSession)
            .where(
                AuthSession.token_family_id == session.token_family_id,
                AuthSession.revoked_at.is_(None),
            )
            .values(revoked_at=now)
        )
        await db.commit()
        raise AppError(
            code=ErrorCode.AUTHENTICATION_REQUIRED,
            message="Sesi tidak valid atau telah digunakan ulang. Silakan login kembali.",
            status_code=401,
        )

    if _as_utc(session.expires_at) <= now:
        session.revoked_at = now
        await db.commit()
        raise AppError(
            code=ErrorCode.TOKEN_EXPIRED,
            message="Refresh token telah kedaluwarsa. Silakan login kembali.",
            status_code=401,
        )

    user = await db.get(User, session.user_id)
    if user is None or not user.is_active:
        raise AppError(
            code=ErrorCode.AUTHENTICATION_REQUIRED,
            message="Akun tidak valid.",
            status_code=401,
        )

    session.rotated_at = now
    result = await _issue_session_tokens(
        db,
        user=user,
        settings=cfg,
        token_family_id=session.token_family_id,
        user_agent=user_agent,
        ip_address=ip_address,
    )
    await db.commit()
    return result


async def logout_session(db: AsyncSession, *, session_id: uuid.UUID) -> None:
    session = await db.get(AuthSession, session_id)
    if session is not None and session.revoked_at is None:
        session.revoked_at = datetime.now(UTC)
        await db.commit()


async def list_user_sessions(
    db: AsyncSession,
    *,
    user_id: uuid.UUID,
) -> list[AuthSession]:
    now = datetime.now(UTC)
    stmt = (
        select(AuthSession)
        .where(
            AuthSession.user_id == user_id,
            AuthSession.revoked_at.is_(None),
            AuthSession.rotated_at.is_(None),
            AuthSession.expires_at > now,
        )
        .order_by(AuthSession.created_at.desc())
    )
    return list((await db.scalars(stmt)).all())


async def revoke_user_session(
    db: AsyncSession,
    *,
    user_id: uuid.UUID,
    target_session_id: uuid.UUID,
) -> None:
    session = await db.scalar(
        select(AuthSession).where(
            AuthSession.id == target_session_id,
            AuthSession.user_id == user_id,
        )
    )
    if session is None:
        raise AppError(
            code=ErrorCode.RESOURCE_NOT_FOUND,
            message="Sesi tidak ditemukan.",
            status_code=404,
        )
    if session.revoked_at is None:
        session.revoked_at = datetime.now(UTC)
        await db.commit()
