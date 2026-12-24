import asyncio
import time
from typing import Any

import httpx

from app.core.config import Settings, get_settings
from app.integrations.ai_providers.base import (
    AIProviderAdapter,
    AIProviderError,
    AIProviderResponse,
)


class OpenAICompatibleAdapter(AIProviderAdapter):
    """Reusable adapter for Groq, OpenRouter, and Jev AI (OpenAI-compatible REST)."""

    def __init__(
        self,
        *,
        provider_name: str,
        base_url: str,
        api_key: str,
        model_name: str,
    ) -> None:
        self.provider_name = provider_name
        self.base_url = base_url.rstrip("/")
        self.api_key = api_key
        self.model_name = model_name

    async def generate(
        self,
        *,
        system_prompt: str,
        user_prompt: str,
        expect_json: bool = False,
        timeout_seconds: int = 45,
    ) -> AIProviderResponse:
        if not self.api_key or not self.base_url:
            raise AIProviderError(
                self.provider_name,
                f"Provider {self.provider_name} belum dikonfigurasi.",
                retryable=True,
            )
        payload: dict[str, Any] = {
            "model": self.model_name,
            "messages": [
                {"role": "system", "content": system_prompt},
                {"role": "user", "content": user_prompt},
            ],
            "temperature": 0.2 if expect_json else 0.4,
        }
        if expect_json:
            payload["response_format"] = {"type": "json_object"}

        start = time.perf_counter()
        try:
            resp = await asyncio.to_thread(
                httpx.post,
                f"{self.base_url}/chat/completions",
                headers={
                    "Authorization": f"Bearer {self.api_key}",
                    "Content-Type": "application/json",
                },
                json=payload,
                timeout=float(timeout_seconds),
            )
        except httpx.HTTPError as exc:
            raise AIProviderError(
                self.provider_name, f"Network error: {type(exc).__name__}"
            ) from exc

        latency_ms = int((time.perf_counter() - start) * 1000)
        if resp.status_code >= 400:
            raise AIProviderError(
                self.provider_name,
                f"Upstream HTTP {resp.status_code}",
                retryable=resp.status_code in {408, 429, 500, 502, 503, 504},
            )
        data = resp.json()
        content = str(data["choices"][0]["message"]["content"])
        return AIProviderResponse(
            content=content,
            provider_name=self.provider_name,
            model_name=self.model_name,
            latency_ms=latency_ms,
        )


class GeminiAdapter(AIProviderAdapter):
    provider_name = "gemini"

    def __init__(self, *, api_key: str, model_name: str = "gemini-2.0-flash") -> None:
        self.api_key = api_key
        self.model_name = model_name

    async def generate(
        self,
        *,
        system_prompt: str,
        user_prompt: str,
        expect_json: bool = False,
        timeout_seconds: int = 45,
    ) -> AIProviderResponse:
        if not self.api_key:
            raise AIProviderError("gemini", "GEMINI_API_KEY belum dikonfigurasi.", retryable=True)
        url = (
            f"https://generativelanguage.googleapis.com/v1beta/models/"
            f"{self.model_name}:generateContent"
        )
        body: dict[str, Any] = {
            "system_instruction": {"parts": [{"text": system_prompt}]},
            "contents": [{"parts": [{"text": user_prompt}]}],
            "generationConfig": {"temperature": 0.2 if expect_json else 0.4},
        }
        if expect_json:
            body["generationConfig"]["responseMimeType"] = "application/json"

        start = time.perf_counter()
        try:
            resp = await asyncio.to_thread(
                httpx.post,
                url,
                params={"key": self.api_key},
                json=body,
                timeout=float(timeout_seconds),
            )
        except httpx.HTTPError as exc:
            raise AIProviderError("gemini", f"Network error: {type(exc).__name__}") from exc

        latency_ms = int((time.perf_counter() - start) * 1000)
        if resp.status_code >= 400:
            raise AIProviderError("gemini", f"Upstream HTTP {resp.status_code}", retryable=True)
        data = resp.json()
        content = str(data["candidates"][0]["content"]["parts"][0]["text"])
        return AIProviderResponse(
            content=content,
            provider_name="gemini",
            model_name=self.model_name,
            latency_ms=latency_ms,
        )


def build_default_providers(settings: Settings | None = None) -> dict[str, AIProviderAdapter]:
    cfg = settings or get_settings()
    return {
        "groq": OpenAICompatibleAdapter(
            provider_name="groq",
            base_url="https://api.groq.com/openai/v1",
            api_key=cfg.GROQ_API_KEY,
            model_name=cfg.GROQ_MODEL,
        ),
        "gemini": GeminiAdapter(
            api_key=cfg.GEMINI_API_KEY,
            model_name=cfg.GEMINI_MODEL,
        ),
        "jev_ai": OpenAICompatibleAdapter(
            provider_name="jev_ai",
            base_url=cfg.JEV_AI_BASE_URL,
            api_key=cfg.JEV_AI_API_KEY,
            model_name="jev-structured-default",
        ),
        "openrouter": OpenAICompatibleAdapter(
            provider_name="openrouter",
            base_url="https://openrouter.ai/api/v1",
            api_key=cfg.OPENROUTER_API_KEY,
            model_name=cfg.OPENROUTER_MODEL,
        ),
    }
