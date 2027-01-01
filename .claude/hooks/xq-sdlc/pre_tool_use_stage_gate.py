#!/usr/bin/env python3
"""PreToolUse: block code edits until intent/<slug>/spec.md is approved (#20)."""
from __future__ import annotations

import os
import sys
from pathlib import Path
from typing import Any

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from common import (
    ACTIVE_FEATURE_FILE,
    allow_warn,
    deny,
    is_code_or_test_path,
    is_known_code_path,
    project_dir,
    project_relative_path,
    read_hook_input,
    resolve_feature_slug,
    shell_write_targets,
    spec_is_approved,
)

WARNING_UNKNOWN = (
    "xq-sdlc stage gate: could not determine the active feature, so this edit was allowed "
    "without checking for an approved spec. Write the feature slug to "
    f"`{ACTIVE_FEATURE_FILE.as_posix()}` to turn the gate on."
)


def writes_code(hook_input: dict[str, Any], project: Path) -> bool:
    tool_name = hook_input.get("tool_name", "")
    tool_input = hook_input.get("tool_input") or {}
    if tool_name in ("Write", "Edit"):
        file_path = tool_input.get("file_path")
        return bool(file_path) and is_code_or_test_path(file_path, project)
    if tool_name in ("Bash", "PowerShell"):
        cwd = Path(hook_input.get("cwd") or project)
        for target in shell_write_targets(tool_input.get("command") or "", cwd):
            # Narrower than Write/Edit: shell commands also write logs and build output
            rel = project_relative_path(str(target), project)
            if rel is not None and is_known_code_path(rel):
                return True
    return False


def main() -> None:
    hook_input = read_hook_input()
    project = project_dir(hook_input)
    if not writes_code(hook_input, project):
        sys.exit(0)

    slug = resolve_feature_slug(project)
    if not slug:
        allow_warn("PreToolUse", WARNING_UNKNOWN)

    if spec_is_approved(project, slug):
        sys.exit(0)

    deny(
        "xq-sdlc stage gate: build edits are blocked until "
        f"`intent/{slug}/spec.md` has `status: approved`. A person must approve the spec "
        "before code changes. If you are working on a different feature, write its slug to "
        f"`{ACTIVE_FEATURE_FILE.as_posix()}`."
    )


if __name__ == "__main__":
    main()
