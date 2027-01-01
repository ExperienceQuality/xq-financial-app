#!/usr/bin/env python3
"""SessionStart: remember the code as it was, so Stop only gates sessions that change it (#21)."""
from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from common import project_dir, read_hook_input, working_tree_state
from gate_state import STATE_FILE, load_json, save_json, set_baseline


def main() -> None:
    hook_input = read_hook_input()
    session_id = hook_input.get("session_id")
    if not session_id:
        sys.exit(0)
    project = project_dir(hook_input)
    state_path = project / STATE_FILE
    state = load_json(state_path)
    if session_id in (state.get("sessions") or {}):
        # Resumed or compacted: keep the original baseline
        sys.exit(0)

    tree = working_tree_state(project)
    if tree is None:
        sys.exit(0)
    set_baseline(state, session_id, tree)
    save_json(state_path, state)


if __name__ == "__main__":
    main()
