from datetime import UTC, datetime
from typing import Any

from pydantic import BaseModel

from app.core.logging import request_id_ctx


def utc_now_iso() -> str:
    return datetime.now(UTC).isoformat().replace("+00:00", "Z")


class ResponseMeta(BaseModel):
    request_id: str
    timestamp: str


class CollectionMeta(ResponseMeta):
    page: int
    page_size: int
    total: int
    has_more: bool


class SuccessResponse[T](BaseModel):
    data: T
    meta: ResponseMeta


class CollectionResponse[T](BaseModel):
    data: list[T]
    meta: CollectionMeta


def ok(data: Any) -> dict[str, Any]:
    return {
        "data": data,
        "meta": {
            "request_id": request_id_ctx.get(),
            "timestamp": utc_now_iso(),
        },
    }


def collection(
    items: list[Any],
    *,
    page: int,
    page_size: int,
    total: int,
) -> dict[str, Any]:
    return {
        "data": items,
        "meta": {
            "request_id": request_id_ctx.get(),
            "timestamp": utc_now_iso(),
            "page": page,
            "page_size": page_size,
            "total": total,
            "has_more": (page * page_size) < total,
        },
    }
