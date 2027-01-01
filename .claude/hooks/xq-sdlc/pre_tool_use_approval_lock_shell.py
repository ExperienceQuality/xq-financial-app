#!/usr/bin/env python3
"""PreToolUse / PreSkillShellCommand: best-effort approval lock for shell (#24)."""
from __future__ import annotations

import os
import re
import sys
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from common import (
    APPROVED_ASSIGNMENT,
    command_looks_like_shell_write,
    command_writes_to_intent,
    deny,
    extract_body_from_gh_command,
    gh_targets_parent_repo,
    load_parent_repo,
    normalize_path,
    project_dir,
    read_file_text,
    read_hook_input,
    status_from_artifact_content,
)


def intent_paths_in_command(command: str, project: Path) -> list[Path]:
    norm = normalize_path(command)
    found: list[Path] = []
    for m in re.finditer(r"([^\s'\";|>&]+?/intent/[^\s'\";|>&]+)", norm):
        candidate = m.group(1)
        p = Path(candidate)
        if not p.is_absolute():
            p = project / candidate.lstrip("./")
        found.append(p)
    return found


def shell_may_set_approved(command: str) -> bool:
    if APPROVED_ASSIGNMENT.search(command):
        return True
    norm = normalize_path(command)
    if "/intent/" not in norm and "intent/" not in norm:
        return False
    if not re.search(r"approved", command, re.IGNORECASE):
        return False
    if re.search(r"s/[^/]*/[^/]*approved", command, re.IGNORECASE):
        return True
    if re.search(r">\s*.*intent/", norm):
        return True
    return False


def block_intent_shell(command: str, project: Path) -> None:
    if not command_writes_to_intent(command):
        return
    if shell_may_set_approved(command) and command_looks_like_shell_write(command):
        deny(
            "xq-sdlc approval lock: shell command would set `status: approved` under intent/. "
            "Only a person can approve by editing the file outside Claude."
        )
    for path in intent_paths_in_command(command, project):
        if not path.suffix == ".md" or not path.is_file():
            continue
        current = read_file_text(path)
        cur_status = status_from_artifact_content(current) if current else None
        if cur_status != "approved":
            if APPROVED_ASSIGNMENT.search(command) and command_looks_like_shell_write(command):
                deny(
                    f"xq-sdlc approval lock: command would approve `{path}` via shell. "
                    "Edit the file directly as a person to approve."
                )
            continue
        if command_looks_like_shell_write(command) and not re.search(
            r"status\s*:\s*['\"]?draft['\"]?", command, re.IGNORECASE
        ):
            deny(
                f"xq-sdlc approval lock: `{path}` is approved. Shell edits must set "
                "`status: draft` in the same change, or a person must edit the file."
            )


def block_parent_gh(command: str, project: Path) -> None:
    parent = load_parent_repo(project)
    if not gh_targets_parent_repo(command, parent):
        return
    body = extract_body_from_gh_command(command)
    if not body:
        if APPROVED_ASSIGNMENT.search(command):
            deny(
                "xq-sdlc approval lock: gh command may set `status: approved` on a parent issue "
                f"in `{parent}`. Only a person can approve by editing the issue body or shared spec comment."
            )
        return
    first = body.lstrip().splitlines()[0] if body.strip() else ""
    if first == "<!-- xq-sdlc:summary -->":
        return
    display = f"{parent} (issue body or shared spec comment)"
    cur_status = status_from_artifact_content(body)
    if first == "<!-- xq-sdlc:spec -->" or body.lstrip().startswith("---"):
        # Cannot know current approval without network; block new approvals only
        if status_from_artifact_content(body) == "approved":
            deny(
                f"xq-sdlc approval lock: Claude cannot set `status: approved` when "
                f"editing `{display}`. Ask the person to approve in GitHub."
            )
        return
    if APPROVED_ASSIGNMENT.search(body):
        deny(
            f"xq-sdlc approval lock: Claude cannot set `status: approved` in `{display}`. "
            "Ask the person to approve by editing the issue body or shared spec comment."
        )


def main() -> None:
    hook_input = read_hook_input()
    tool_input = hook_input.get("tool_input") or {}
    command = tool_input.get("command") or ""
    if not command:
        sys.exit(0)
    project = project_dir(hook_input)
    block_intent_shell(command, project)
    block_parent_gh(command, project)
    sys.exit(0)


if __name__ == "__main__":
    main()