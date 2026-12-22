from collections.abc import AsyncGenerator

from sqlalchemy import text
from sqlalchemy.ext.asyncio import (
    AsyncEngine,
    AsyncSession,
    async_sessionmaker,
    create_async_engine,
)

from app.core.config import Settings, get_settings


def _patch_aiomysql_escape_bytes() -> None:
    """Work around PyMySQL 2.x where escape_bytes_prefixed is a str instead of callable."""
    try:
        import aiomysql.connection as aiomysql_conn

        if not callable(getattr(aiomysql_conn, "escape_bytes_prefixed", None)):
            aiomysql_conn.escape_bytes_prefixed = lambda val, mapping=None: (  # type: ignore[assignment]
                f"X'{val.hex()}'"
            )
    except ImportError:
        pass


def create_engine_from_settings(settings: Settings) -> AsyncEngine:
    url = settings.async_database_url
    if url.startswith("mysql+aiomysql"):
        _patch_aiomysql_escape_bytes()
    kwargs: dict[str, object] = {
        "echo": settings.APP_DEBUG,
        "pool_pre_ping": True,
    }
    if not url.startswith("sqlite"):
        kwargs.update(
            {
                "pool_size": settings.DATABASE_POOL_SIZE,
                "max_overflow": settings.DATABASE_MAX_OVERFLOW,
                "pool_timeout": settings.DATABASE_POOL_TIMEOUT_SECONDS,
                "pool_recycle": 1800,
            }
        )
    return create_async_engine(url, **kwargs)


_engine: AsyncEngine | None = None
_session_factory: async_sessionmaker[AsyncSession] | None = None


def init_db(settings: Settings | None = None) -> None:
    global _engine, _session_factory
    cfg = settings or get_settings()
    _engine = create_engine_from_settings(cfg)
    _session_factory = async_sessionmaker(
        bind=_engine,
        class_=AsyncSession,
        expire_on_commit=False,
        autoflush=False,
    )


async def dispose_db() -> None:
    global _engine, _session_factory
    if _engine is not None:
        await _engine.dispose()
    _engine = None
    _session_factory = None


def get_session_factory() -> async_sessionmaker[AsyncSession]:
    if _session_factory is None:
        init_db()
    assert _session_factory is not None
    return _session_factory


async def get_db() -> AsyncGenerator[AsyncSession, None]:
    factory = get_session_factory()
    async with factory() as session:
        yield session


async def check_db_ready() -> bool:
    """Lightweight readiness probe (SELECT 1). Never run expensive queries."""
    if _engine is None:
        return False
    try:
        async with _engine.connect() as conn:
            await conn.execute(text("SELECT 1"))
        return True
    except Exception:
        return False
