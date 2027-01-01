#!/usr/bin/env python3
"""Stop hook: require passing verify since last code change (#21)."""
from __future__ import annotations

import os
import sys
from typing import Any, Optional

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from common import (
    FINGERPRINT_UNAVAILABLE,
    deny,
    project_dir,
    read_hook_input,
    working_tree_state,
)
from gate_state import (
    STATE_FILE,
    VERIFY_FILE,
    load_json,
    now,
    parse_time,
    save_json,
    set_baseline,
)

MAX_CONSECUTIVE_BLOCKS = 3


def block_reason(
    tree: str, verify: dict[str, Any], baseline: Optional[dict[str, Any]]
) -> Optional[str]:
    """Why the session may not stop yet, or None when it may."""
    if verify.get("passed") is True and verify.get("tree_state") == tree:
        return None
    if baseline and baseline.get("tree") == tree:
        failed_this_session = verify.get("passed") is False and parse_time(
            verify.get("finished_at")
        ) >= parse_time(baseline.get("started_at"))
        if not failed_this_session:
            return None
    if tree == FINGERPRINT_UNAVAILABLE:
        return (
            "xq-sdlc verify gate: git could not read the working tree, so the last verify "
            "cannot be checked. Run `git status` to find the problem."
        )
    if verify.get("passed") is not True:
        return "xq-sdlc verify gate: no passing verify run on record. Run the **verify** skill."
    return (
        "xq-sdlc verify gate: code changed since the last passing verify. "
        "Run the **verify** skill again."
    )


def main() -> None:
    hook_input = read_hook_input()
    project = project_dir(hook_input)
    tree = working_tree_state(project)
    if tree is None:
        sys.exit(0)

    state_path = project / STATE_FILE
    state = load_json(state_path)
    streak = int(state.get("consecutive_blocks", 0))
    streak_tree = state.get("tree_at_streak_start")
    session_id = hook_input.get("session_id")
    baseline = (state.get("sessions") or {}).get(session_id)
    if session_id and baseline is None:
        # SessionStart did not run for this session, for example because xq-sdlc was
        # installed or upgraded during it. Gate changes from here on.
        set_baseline(state, session_id, tree)
        save_json(state_path, state)
        sys.exit(0)

    reason = block_reason(tree, load_json(project / VERIFY_FILE), baseline)
    if reason is None:
        if streak:
            state.update(consecutive_blocks=0, tree_at_streak_start=None)
            save_json(state_path, state)
        sys.exit(0)

    if streak >= MAX_CONSECUTIVE_BLOCKS and streak_tree == tree:
        state.update(consecutive_blocks=0, tree_at_streak_start=None, allowed_stop_at=now())
        save_json(state_path, state)
        print(
            '{"systemMessage": "xq-sdlc verify gate: allowing stop after repeated blocks '
            'without progress. The code is NOT verified."}'
        )
        sys.exit(0)

    state.update(
        consecutive_blocks=streak + 1 if streak_tree == tree else 1,
        tree_at_streak_start=tree,
        last_blocked_at=now(),
    )
    save_json(state_path, state)
    deny(reason)


if __name__ == "__main__":
    main()
