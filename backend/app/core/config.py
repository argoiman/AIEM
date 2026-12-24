from functools import lru_cache
from urllib.parse import quote_plus

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Application settings loaded from environment variables."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        case_sensitive=True,
        extra="ignore",
    )

    # Application
    APP_ENV: str = "development"
    APP_NAME: str = "AIEM API"
    APP_VERSION: str = "0.1.0"
    APP_DEBUG: bool = False
    APP_SECRET_KEY: str = Field(default="dev-insecure-change-me-32-chars-minimum")

    # JWT & Session
    JWT_SIGNING_KEY: str = Field(default="dev-jwt-insecure-change-me-32-chars-min")
    JWT_ALGORITHM: str = "HS256"
    ACCESS_TOKEN_TTL_MINUTES: int = 480
    REFRESH_TOKEN_TTL_DAYS: int = 30

    # CORS
    CORS_ORIGINS: str = "http://localhost:3000,http://localhost:8080"

    # MySQL 8.x
    MYSQL_HOST: str = "127.0.0.1"
    MYSQL_PORT: int = 3306
    MYSQL_DATABASE: str = "aiem"
    MYSQL_USER: str = "aiem_app"
    MYSQL_PASSWORD: str = ""
    DATABASE_POOL_SIZE: int = 5
    DATABASE_MAX_OVERFLOW: int = 2
    DATABASE_POOL_TIMEOUT_SECONDS: int = 10
    DATABASE_URL_OVERRIDE: str = ""

    # Redis (optional)
    REDIS_ENABLED: bool = False
    REDIS_URL: str = "redis://redis:6379/0"

    # Private File Storage
    STORAGE_BACKEND: str = "local"
    STORAGE_LOCAL_ROOT: str = "./local_storage"
    MAX_UPLOAD_BYTES: int = 10_485_760  # 10 MB default (no meeting audio in v1.1)

    # AI Gateway Policy & Provider Secrets (backend only)
    AI_ENABLED: bool = True
    AI_MAX_CONCURRENT_JOBS: int = 2
    AI_DEFAULT_TIMEOUT_SECONDS: int = 45
    AI_MAX_RETRIES: int = 1
    AI_DAILY_QA_QUOTA_PER_USER: int = 20
    GROQ_API_KEY: str = ""
    GROQ_MODEL: str = "openai/gpt-oss-20b"
    GEMINI_API_KEY: str = ""
    GEMINI_MODEL: str = "gemini-2.5-flash"
    JEV_AI_API_KEY: str = ""
    JEV_AI_BASE_URL: str = ""
    OPENROUTER_API_KEY: str = ""
    OPENROUTER_MODEL: str = "openai/gpt-4o-mini"

    # Google Identity Verification
    GOOGLE_OAUTH_CLIENT_ID: str = ""

    # Logging
    LOG_LEVEL: str = "INFO"
    LOG_FORMAT: str = "json"

    @property
    def cors_origin_list(self) -> list[str]:
        return [o.strip() for o in self.CORS_ORIGINS.split(",") if o.strip()]

    @property
    def async_database_url(self) -> str:
        if self.DATABASE_URL_OVERRIDE:
            return self.DATABASE_URL_OVERRIDE
        user = quote_plus(self.MYSQL_USER)
        password = quote_plus(self.MYSQL_PASSWORD)
        return (
            f"mysql+aiomysql://{user}:{password}"
            f"@{self.MYSQL_HOST}:{self.MYSQL_PORT}/{self.MYSQL_DATABASE}?charset=utf8mb4"
        )

    @property
    def sync_database_url(self) -> str:
        if self.DATABASE_URL_OVERRIDE:
            return self.DATABASE_URL_OVERRIDE.replace("+aiosqlite", "").replace(
                "+aiomysql", "+pymysql"
            )
        user = quote_plus(self.MYSQL_USER)
        password = quote_plus(self.MYSQL_PASSWORD)
        return (
            f"mysql+pymysql://{user}:{password}"
            f"@{self.MYSQL_HOST}:{self.MYSQL_PORT}/{self.MYSQL_DATABASE}?charset=utf8mb4"
        )

    @property
    def is_production(self) -> bool:
        return self.APP_ENV.lower() == "production"


@lru_cache
def get_settings() -> Settings:
    return Settings()
