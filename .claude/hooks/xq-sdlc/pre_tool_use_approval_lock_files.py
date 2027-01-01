#!/usr/bin/env python3
"""PreToolUse Write|Edit: approval lock for intent artifacts (#24)."""
from __future__ import annotations

import os
import sys
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from common import (
    artifact_under_intent,
    check_approval_lock_content,
    compute_post_edit_content,
    deny,
    normalize_path,
    project_dir,
    read_file_text,
    read_hook_input,
    status_from_artifact_content,
)


def main() -> None:
    hook_input = read_hook_input()
    tool_name = hook_input.get("tool_name", "")
    if tool_name not in ("Write", "Edit"):
        sys.exit(0)
    tool_input = hook_input.get("tool_input") or {}
    file_path = tool_input.get("file_path")
    if not file_path or not artifact_under_intent(file_path):
        sys.exit(0)

    project = project_dir(hook_input)
    path = Path(file_path)
    try:
        display = normalize_path(str(path.resolve().relative_to(project.resolve())))
    except ValueError:
        display = normalize_path(str(path.resolve()))

    new_content = compute_post_edit_content(tool_name, tool_input, project)
    if new_content is None:
        sys.exit(0)

    current = read_file_text(path)
    message = check_approval_lock_content(current, new_content, display)
    if message:
        deny(message)
    sys.exit(0)


if __name__ == "__main__":
    main()