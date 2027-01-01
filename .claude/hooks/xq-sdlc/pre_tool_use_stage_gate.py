#!/usr/bin/env python3
"""PreToolUse: block code edits until intent/<slug>/spec.md is approved (#20)."""
from __future__ import annotations

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from common import (
    deny,
    is_code_or_test_path,
    is_under_intent,
    project_dir,
    read_hook_input,
    resolve_feature_slug,
    spec_is_approved,
    spec_path,
)

WARNING_UNKNOWN = (
    "xq-sdlc stage gate: could not determine active feature; allowing edit. "
    "Use paths under intent/<feature-slug>/ or keep a single feature folder."
)


def main() -> None:
    hook_input = read_hook_input()
    tool_name = hook_input.get("tool_name", "")
    if tool_name not in ("Write", "Edit"):
        sys.exit(0)
    tool_input = hook_input.get("tool_input") or {}
    file_path = tool_input.get("file_path")
    if not file_path:
        sys.exit(0)
    if is_under_intent(file_path):
        sys.exit(0)
    if not is_code_or_test_path(file_path, project_dir(hook_input)):
        sys.exit(0)

    project = project_dir(hook_input)
    slug = resolve_feature_slug(file_path, project)
    if not slug:
        print(WARNING_UNKNOWN, file=sys.stderr)
        sys.exit(0)

    if spec_is_approved(project, slug):
        sys.exit(0)

    spec = spec_path(project, slug)
    deny(
        "xq-sdlc stage gate: build edits are blocked until "
        f"`{spec}` has `status: approved`. A person must approve the spec before code changes."
    )


if __name__ == "__main__":
    main()