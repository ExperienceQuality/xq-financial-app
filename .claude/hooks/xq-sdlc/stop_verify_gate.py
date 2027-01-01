#!/usr/bin/env python3
"""Stop hook: require passing verify since last code change (#21)."""
from __future__ import annotations

import json
import os
import sys
from datetime import datetime, timezone
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from common import (
    VerifyRecord,
    deny,
    project_dir,
    read_hook_input,
    working_tree_state,
)

STATE_FILE = "stop-gate-state.json"
VERIFY_FILE = "last-verify.json"
MAX_CONSECUTIVE_BLOCKS = 3


def load_json(path: Path) -> dict:
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        return {}


def save_state(path: Path, data: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")


def main() -> None:
    hook_input = read_hook_input()
    if hook_input.get("stop_hook_active"):
        # Already continued from a stop hook; avoid tight loops with cap below anyway
        pass

    project = project_dir(hook_input)
    state_path = project / ".xq-sdlc" / STATE_FILE
    verify_path = project / ".xq-sdlc" / VERIFY_FILE
    tree = working_tree_state(project)
    if tree is None:
        sys.exit(0)

    state = load_json(state_path)
    streak = int(state.get("consecutive_blocks", 0))
    streak_tree = state.get("tree_at_streak_start")

    verify_raw = load_json(verify_path)
    verify = VerifyRecord.from_json(verify_raw) if verify_raw else None

    needs_block = False
    reason = (
        "xq-sdlc verify gate: run the **verify** skill before stopping. "
        "Build, lint, and test must pass and be recorded in `.xq-sdlc/last-verify.json`."
    )
    if verify is None or not verify.passed:
        needs_block = True
        reason = (
            "xq-sdlc verify gate: no passing verify run on record. Run the **verify** skill."
        )
    elif verify.tree_state != tree:
        needs_block = True
        reason = (
            "xq-sdlc verify gate: code changed since the last passing verify. "
            "Run the **verify** skill again."
        )

    if not needs_block:
        if streak:
            save_state(state_path, {"consecutive_blocks": 0, "tree_at_streak_start": None})
        sys.exit(0)

    if streak >= MAX_CONSECUTIVE_BLOCKS and streak_tree == tree:
        save_state(
            state_path,
            {
                "consecutive_blocks": 0,
                "tree_at_streak_start": None,
                "allowed_stop_at": datetime.now(timezone.utc).isoformat(),
            },
        )
        print(
            "xq-sdlc verify gate: allowing stop after repeated blocks without progress.",
            file=sys.stderr,
        )
        sys.exit(0)

    new_streak = streak + 1 if streak_tree == tree else 1
    save_state(
        state_path,
        {
            "consecutive_blocks": new_streak,
            "tree_at_streak_start": tree if new_streak == 1 else streak_tree,
            "last_blocked_at": datetime.now(timezone.utc).isoformat(),
        },
    )
    deny(reason)


if __name__ == "__main__":
    main()