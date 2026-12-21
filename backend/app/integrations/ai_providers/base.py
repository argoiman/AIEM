from abc import ABC, abstractmethod
from dataclasses import dataclass


class AIProviderError(Exception):
    """Transient or configuration error raised by an upstream AI provider."""

    def __init__(self, provider: str, message: str, retryable: bool = True) -> None:
        super().__init__(message)
        self.provider = provider
        self.retryable = retryable


@dataclass(frozen=True)
class AIProviderResponse:
    content: str
    provider_name: str
    model_name: str
    latency_ms: int


class AIProviderAdapter(ABC):
    provider_name: str

    @abstractmethod
    async def generate(
        self,
        *,
        system_prompt: str,
        user_prompt: str,
        expect_json: bool = False,
        timeout_seconds: int = 45,
    ) -> AIProviderResponse:
        """Invoke the upstream AI provider and return raw text/JSON content."""
