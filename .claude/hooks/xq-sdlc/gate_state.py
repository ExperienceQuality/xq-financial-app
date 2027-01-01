"""Local state shared by the SessionStart and Stop hooks (.xq-sdlc/stop-gate-state.json)."""
from __future__ import annotations

import json
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

STATE_FILE = Path(".xq-sdlc") / "stop-gate-state.json"
VERIFY_FILE = Path(".xq-sdlc") / "last-verify.json"
MAX_SESSIONS = 20


def now() -> str:
    return datetime.now(timezone.utc).isoformat()


def parse_time(value: Any) -> datetime:
    """Parse an ISO 8601 time; anything unreadable counts as the distant past."""
    try:
        parsed = datetime.fromisoformat(str(value).replace("Z", "+00:00"))
    except ValueError:
        return datetime.min.replace(tzinfo=timezone.utc)
    return parsed if parsed.tzinfo else parsed.replace(tzinfo=timezone.utc)


def load_json(path: Path) -> dict[str, Any]:
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}
    return data if isinstance(data, dict) else {}


def set_baseline(state: dict[str, Any], session_id: str, tree: str) -> None:
    """Record the code as it was when this session was first seen."""
    sessions = {**(state.get("sessions") or {}), session_id: {"tree": tree, "started_at": now()}}
    state["sessions"] = dict(list(sessions.items())[-MAX_SESSIONS:])


def save_json(path: Path, data: dict[str, Any]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
