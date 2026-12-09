from collections.abc import AsyncGenerator

import pytest
from httpx import ASGITransport, AsyncClient

import app.db.models  # noqa: F401
from app.core.config import Settings
from app.db.base import Base
from app.db.session import get_session_factory
from app.main import create_app


@pytest.fixture
async def client() -> AsyncGenerator[AsyncClient, None]:
    settings = Settings(
        APP_ENV="testing",
        DATABASE_URL_OVERRIDE="sqlite+aiosqlite:///:memory:",
        LOG_FORMAT="json",
    )
    app = create_app(settings)
    async with app.router.lifespan_context(app):
        factory = get_session_factory()
        async with factory.kw["bind"].begin() as conn:
            await conn.run_sync(Base.metadata.create_all)
        transport = ASGITransport(app=app)
        async with AsyncClient(transport=transport, base_url="http://test") as ac:
            yield ac
