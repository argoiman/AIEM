import hashlib
import secrets
import uuid
from datetime import UTC, datetime, timedelta
from typing import Any

import httpx
import jwt
from argon2 import PasswordHasher
from argon2.exceptions import VerifyMismatchError

from app.core.config import Settings, get_settings
from app.core.errors import AppError, ErrorCode

_ph = PasswordHasher()


def hash_password(password: str) -> str:
    return _ph.hash(password)


def verify_password(password: str, password_hash: str) -> bool:
    try:
        return _ph.verify(password_hash, password)
    except VerifyMismatchError:
        return False


def generate_opaque_token(nbytes: int = 36) -> str:
    return secrets.token_urlsafe(nbytes)


def hash_opaque_token(raw_token: str) -> str:
    return hashlib.sha256(raw_token.encode("utf-8")).hexdigest()


def create_access_token(
    *,
    user_id: uuid.UUID,
    session_id: uuid.UUID,
    settings: Settings | None = None,
) -> tuple[str, int]:
    cfg = settings or get_settings()
    now = datetime.now(UTC)
    ttl_seconds = cfg.ACCESS_TOKEN_TTL_MINUTES * 60
    payload: dict[str, Any] = {
        "sub": str(user_id),
        "sid": str(session_id),
        "jti": str(uuid.uuid4()),
        "iat": int(now.timestamp()),
        "exp": int((now + timedelta(seconds=ttl_seconds)).timestamp()),
        "type": "access",
    }
    token = jwt.encode(payload, cfg.JWT_SIGNING_KEY, algorithm=cfg.JWT_ALGORITHM)
    return token, ttl_seconds


def decode_access_token(token: str, settings: Settings | None = None) -> dict[str, Any]:
    cfg = settings or get_settings()
    try:
        payload = jwt.decode(
            token,
            cfg.JWT_SIGNING_KEY,
            algorithms=[cfg.JWT_ALGORITHM],
        )
    except jwt.ExpiredSignatureError as exc:
        raise AppError(
            code=ErrorCode.TOKEN_EXPIRED,
            message="Sesi akses telah kedaluwarsa. Silakan refresh token.",
            status_code=401,
        ) from exc
    except jwt.PyJWTError as exc:
        raise AppError(
            code=ErrorCode.AUTHENTICATION_REQUIRED,
            message="Token autentikasi tidak valid.",
            status_code=401,
        ) from exc

    if payload.get("type") != "access" or not payload.get("sub") or not payload.get("sid"):
        raise AppError(
            code=ErrorCode.AUTHENTICATION_REQUIRED,
            message="Token autentikasi tidak valid.",
            status_code=401,
        )
    return payload


async def verify_google_id_token(id_token: str, settings: Settings | None = None) -> dict[str, str]:
    """Server-side verification of Google ID token (issuer, audience, expiry)."""
    cfg = settings or get_settings()
    if not cfg.GOOGLE_OAUTH_CLIENT_ID:
        raise AppError(
            code=ErrorCode.DEPENDENCY_UNAVAILABLE,
            message="Google Sign-In belum dikonfigurasi pada server.",
            status_code=503,
        )

    try:
        async with httpx.AsyncClient(timeout=10.0) as client:
            resp = await client.get(
                "https://oauth2.googleapis.com/tokeninfo",
                params={"id_token": id_token},
            )
    except httpx.HTTPError as exc:
        raise AppError(
            code=ErrorCode.DEPENDENCY_UNAVAILABLE,
            message="Gagal memverifikasi token Google.",
            status_code=503,
        ) from exc

    if resp.status_code != 200:
        raise AppError(
            code=ErrorCode.AUTHENTICATION_REQUIRED,
            message="Token Google tidak valid.",
            status_code=401,
        )

    data = resp.json()
    aud = data.get("aud")
    iss = data.get("iss")
    email = data.get("email")
    sub = data.get("sub")
    email_verified = str(data.get("email_verified", "")).lower() == "true"

    if (
        aud != cfg.GOOGLE_OAUTH_CLIENT_ID
        or iss not in {"accounts.google.com", "https://accounts.google.com"}
        or not email
        or not sub
        or not email_verified
    ):
        raise AppError(
            code=ErrorCode.AUTHENTICATION_REQUIRED,
            message="Klaim token Google tidak valid atau email belum terverifikasi.",
            status_code=401,
        )

    return {
        "sub": str(sub),
        "email": str(email).lower(),
        "full_name": str(data.get("name") or email.split("@")[0]),
        "avatar_url": str(data.get("picture") or ""),
    }
