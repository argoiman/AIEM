"""Background worker process entrypoint (Phase 5 jobs)."""

import asyncio
import logging

from app.core.config import get_settings
from app.core.logging import configure_logging

logger = logging.getLogger("aiem.worker")


async def run_worker() -> None:
    settings = get_settings()
    configure_logging(
        level=settings.LOG_LEVEL,
        log_format=settings.LOG_FORMAT,
        service=f"{settings.APP_NAME}-worker",
        environment=settings.APP_ENV,
    )
    logger.info("worker_started", extra={"extra_data": {"redis_enabled": settings.REDIS_ENABLED}})
    while True:
        await asyncio.sleep(30)


if __name__ == "__main__":
    asyncio.run(run_worker())
