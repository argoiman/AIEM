import secrets
import uuid
from datetime import UTC, datetime, timedelta
from typing import Any

from fastapi import APIRouter, Depends, Query, WebSocket, WebSocketDisconnect, status

from app.api.deps import ProjectContext, get_project_context
from app.core.schemas import ok

router = APIRouter(tags=["Realtime WebSocket"])

# Short-lived one-time tickets so JWT access tokens never appear in WS URL query logs
_ws_tickets: dict[str, tuple[uuid.UUID, uuid.UUID, datetime]] = {}


class ProjectConnectionManager:
    """In-process WebSocket hub per project (extensible with Redis Pub/Sub)."""

    def __init__(self) -> None:
        self._connections: dict[uuid.UUID, set[WebSocket]] = {}

    async def connect(self, project_id: uuid.UUID, ws: WebSocket) -> None:
        await ws.accept()
        self._connections.setdefault(project_id, set()).add(ws)

    def disconnect(self, project_id: uuid.UUID, ws: WebSocket) -> None:
        if project_id in self._connections:
            self._connections[project_id].discard(ws)

    async def broadcast_event(
        self,
        *,
        project_id: uuid.UUID,
        event_type: str,
        resource_type: str,
        resource_id: str,
        version: int,
        data: dict[str, Any],
    ) -> None:
        envelope = {
            "event_id": str(uuid.uuid4()),
            "event_type": event_type,
            "project_id": str(project_id),
            "resource_type": resource_type,
            "resource_id": resource_id,
            "version": version,
            "occurred_at": datetime.now(UTC).isoformat().replace("+00:00", "Z"),
            "data": data,
        }
        dead: list[WebSocket] = []
        for ws in list(self._connections.get(project_id, ())):
            try:
                await ws.send_json(envelope)
            except Exception:
                dead.append(ws)
        for ws in dead:
            self.disconnect(project_id, ws)


ws_manager = ProjectConnectionManager()


@router.post("/projects/{project_id}/ws/ticket")
async def issue_ws_ticket(
    ctx: ProjectContext = Depends(get_project_context),
) -> dict[str, object]:
    """Issue a 30-second one-time WebSocket ticket for an authorized project member."""
    ticket = secrets.token_urlsafe(32)
    expires_at = datetime.now(UTC) + timedelta(seconds=30)
    _ws_tickets[ticket] = (ctx.project.id, ctx.user.id, expires_at)
    return ok({"ticket": ticket, "expires_in_seconds": 30})


@router.websocket("/ws/projects/{project_id}")
async def project_websocket(
    websocket: WebSocket,
    project_id: uuid.UUID,
    ticket: str = Query(default=""),
) -> None:
    record = _ws_tickets.pop(ticket, None)
    now = datetime.now(UTC)
    if record is None or record[0] != project_id or record[2] <= now:
        await websocket.close(code=status.WS_1008_POLICY_VIOLATION)
        return

    await ws_manager.connect(project_id, websocket)
    try:
        await websocket.send_json(
            {
                "event_id": str(uuid.uuid4()),
                "event_type": "connection.established",
                "project_id": str(project_id),
                "resource_type": "project",
                "resource_id": str(project_id),
                "version": 1,
                "occurred_at": now.isoformat().replace("+00:00", "Z"),
                "data": {"status": "connected"},
            }
        )
        while True:
            msg = await websocket.receive_text()
            if msg == "ping":
                await websocket.send_text("pong")
    except WebSocketDisconnect:
        ws_manager.disconnect(project_id, websocket)
