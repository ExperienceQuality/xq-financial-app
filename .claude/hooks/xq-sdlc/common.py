"""Shared helpers for xq-sdlc Claude Code hooks."""
from __future__ import annotations

import hashlib
import json
import os
import re
import subprocess
import sys
from dataclasses import dataclass
from pathlib import Path
from typing import Any, Optional

INTENT_SEGMENT = re.compile(r"/intent/([^/]+)/")
STATUS_APPROVED = "approved"
STATUS_DRAFT = "draft"

CODE_PATH_MARKERS = (
    "/src/",
    "/lib/",
    "/test/",
    "/tests/",
    "/pkg/",
    "/app/",
    "/cmd/",
    "/internal/",
    "/hooks/",
)
CODE_EXTENSIONS = frozenset(
    {
        ".py",
        ".js",
        ".ts",
        ".tsx",
        ".jsx",
        ".go",
        ".rs",
        ".java",
        ".kt",
        ".rb",
        ".php",
        ".c",
        ".cc",
        ".cpp",
        ".h",
        ".hpp",
        ".cs",
        ".swift",
        ".sh",
        ".bash",
        ".zsh",
        ".scala",
        ".vue",
        ".svelte",
        ".sql",
        ".gradle",
        ".toml",
        ".yaml",
        ".yml",
    }
)


def read_hook_input() -> dict[str, Any]:
    try:
        raw = sys.stdin.read()
        if not raw.strip():
            return {}
        return json.loads(raw)
    except (json.JSONDecodeError, OSError):
        return {}


def project_dir(hook_input: dict[str, Any]) -> Path:
    for key in ("CLAUDE_PROJECT_DIR",):
        val = os.environ.get(key)
        if val:
            return Path(val).resolve()
    cwd = hook_input.get("cwd")
    if cwd:
        return Path(cwd).resolve()
    return Path.cwd().resolve()


def normalize_path(path: str) -> str:
    return path.replace("\\", "/")


def is_under_intent(file_path: str) -> bool:
    return "/intent/" in normalize_path(file_path)


def intent_feature_slug(file_path: str) -> Optional[str]:
    m = INTENT_SEGMENT.search(normalize_path(file_path))
    return m.group(1) if m else None


def list_intent_features(project: Path) -> list[str]:
    intent_root = project / "intent"
    if not intent_root.is_dir():
        return []
    return sorted(
        p.name
        for p in intent_root.iterdir()
        if p.is_dir() and not p.name.startswith(".")
    )


def resolve_feature_slug(file_path: Optional[str], project: Path) -> Optional[str]:
    if file_path:
        slug = intent_feature_slug(file_path)
        if slug:
            return slug
    features = list_intent_features(project)
    if len(features) == 1:
        return features[0]
    return None


def spec_path(project: Path, slug: str) -> Path:
    return project / "intent" / slug / "spec.md"


def read_file_text(path: Path) -> Optional[str]:
    try:
        return path.read_text(encoding="utf-8")
    except OSError:
        return None


def parse_frontmatter_yaml(content: str) -> dict[str, str]:
    """Parse simple key: value lines from a YAML frontmatter block."""
    lines = content.splitlines()
    if not lines or lines[0].strip() != "---":
        return {}
    out: dict[str, str] = {}
    i = 1
    while i < len(lines) and lines[i].strip() != "---":
        line = lines[i]
        if ":" in line and not line.strip().startswith("#"):
            key, _, val = line.partition(":")
            out[key.strip()] = val.strip().strip("\"'")
        i += 1
    return out


def parse_status_block_after_marker(content: str, marker: str) -> dict[str, str]:
    lines = content.splitlines()
    if not lines or lines[0].strip() != marker:
        return {}
    idx = 1
    while idx < len(lines) and not lines[idx].strip():
        idx += 1
    if idx >= len(lines) or lines[idx].strip() != "---":
        return {}
    inner = "\n".join(lines[idx:])
    return parse_frontmatter_yaml(inner)


def status_from_artifact_content(content: str) -> Optional[str]:
    text = content.lstrip("\ufeff")
    if text.startswith("<!-- xq-sdlc:spec -->"):
        fields = parse_status_block_after_marker(text, "<!-- xq-sdlc:spec -->")
    elif text.startswith("---"):
        fields = parse_frontmatter_yaml(text)
    else:
        return None
    raw = fields.get("status")
    if raw is None:
        return None
    return normalize_status_value(raw)


def normalize_status_value(raw: str) -> str:
    val = raw.strip().strip("\"'").lower()
    return val


def is_approved_status(status: Optional[str]) -> bool:
    return status == STATUS_APPROVED


def spec_is_approved(project: Path, slug: str) -> bool:
    content = read_file_text(spec_path(project, slug))
    if content is None:
        return False
    return is_approved_status(status_from_artifact_content(content))


def is_code_or_test_path(file_path: str, project: Path) -> bool:
    norm = normalize_path(file_path)
    rel_try = norm
    try:
        rel = Path(norm).resolve().relative_to(project.resolve())
        rel_try = str(rel).replace("\\", "/")
    except ValueError:
        pass
    if rel_try.startswith("intent/"):
        return False
    if rel_try.startswith(".xq-sdlc/"):
        return False
    for marker in CODE_PATH_MARKERS:
        if marker in f"/{rel_try}/" or rel_try.startswith(marker.lstrip("/")):
            return True
    suffix = Path(rel_try).suffix.lower()
    if suffix in CODE_EXTENSIONS:
        return True
    # Default: any non-intent path outside .xq-sdlc is build surface
    if not rel_try.startswith("docs/") and not rel_try.endswith(".md"):
        return True
    return False


def apply_edit(content: str, old_string: str, new_string: str, replace_all: bool) -> Optional[str]:
    if old_string not in content:
        return None
    if replace_all:
        return content.replace(old_string, new_string)
    return content.replace(old_string, new_string, 1)


def compute_post_edit_content(
    tool_name: str, tool_input: dict[str, Any], project: Path
) -> Optional[str]:
    file_path = tool_input.get("file_path")
    if not file_path:
        return None
    path = Path(file_path)
    if tool_name == "Write":
        return tool_input.get("content")
    if tool_name == "Edit":
        current = read_file_text(path)
        if current is None:
            return None
        old_s = tool_input.get("old_string")
        new_s = tool_input.get("new_string")
        if old_s is None or new_s is None:
            return None
        return apply_edit(
            current,
            old_s,
            new_s,
            bool(tool_input.get("replace_all")),
        )
    return None


def artifact_under_intent(file_path: str) -> bool:
    norm = normalize_path(file_path)
    return "/intent/" in norm and norm.endswith(".md")


def approval_would_set_approved(content: str, current_status: Optional[str]) -> bool:
    new_status = status_from_artifact_content(content)
    if new_status != STATUS_APPROVED:
        return False
    return current_status != STATUS_APPROVED


def approval_edit_allowed(current: Optional[str], new: Optional[str]) -> bool:
    if current != STATUS_APPROVED:
        return True
    return new == STATUS_DRAFT


def check_approval_lock_content(
    current_content: Optional[str], new_content: str, display_path: str
) -> Optional[str]:
    cur = status_from_artifact_content(current_content) if current_content else None
    new = status_from_artifact_content(new_content)
    if approval_would_set_approved(new_content, cur):
        return (
            f"xq-sdlc approval lock: Claude cannot set `status: approved` in `{display_path}`. "
            "Only a person can approve, by editing the file themselves, outside Claude. "
            "Leave the status as `in-review` and ask the person to approve."
        )
    if not approval_edit_allowed(cur, new):
        return (
            f"xq-sdlc approval lock: `{display_path}` is approved. To change it, set "
            "`status: draft` in the same edit, then ask the person to approve it again."
        )
    return None


APPROVED_ASSIGNMENT = re.compile(
    r"status\s*:\s*['\"]?approved['\"]?",
    re.IGNORECASE,
)


def command_writes_to_intent(command: str) -> bool:
    norm = normalize_path(command)
    return "/intent/" in norm or "intent/" in norm


def command_looks_like_shell_write(command: str) -> bool:
    patterns = (
        r">\s*",
        r">>",
        r"\btee\b",
        r"sed\s+-i",
        r"perl\s+-i",
        r"\bcp\b",
        r"\bmv\b",
    )
    return any(re.search(p, command) for p in patterns)


def load_parent_repo(project: Path) -> str:
    cfg = project / ".xq-sdlc" / "config.yml"
    text = read_file_text(cfg)
    if not text:
        return "ExperienceQuality/.github"
    m = re.search(r"^parent_repo:\s*(\S+)", text, re.MULTILINE)
    return m.group(1) if m else "ExperienceQuality/.github"


def gh_targets_parent_repo(command: str, parent_repo: str) -> bool:
    if "gh " not in command and "gh\n" not in command:
        return False
    owner_repo = parent_repo.replace("/", r"[/\\]")
    if re.search(rf"\b{re.escape(parent_repo)}\b", command):
        return True
    if re.search(rf"\b{owner_repo}\b", command):
        return True
    # gh -R owner/repo
    if re.search(r"-R\s+\S+", command) and parent_repo.split("/")[-1] in command:
        return True
    return bool(
        re.search(r"gh\s+issue\s+(create|edit|comment)", command)
        or re.search(r"gh\s+api\s+.*issues", command)
    )


def extract_body_from_gh_command(command: str) -> Optional[str]:
    """Best-effort: inline body or body-file path contents referenced in command."""
    m = re.search(r"--body-file\s+([^\s'\"]+|'[^']*'|\"[^\"]*\")", command)
    if m:
        path = m.group(1).strip("'\"")
        return read_file_text(Path(path))
    m = re.search(r"--body\s+(['\"])(.+?)\1", command, re.DOTALL)
    if m:
        return m.group(2)
    m = re.search(r"--body\s+(\S+)", command)
    if m:
        token = m.group(1)
        if not token.startswith("-"):
            return token
    return None


def working_tree_state(project: Path) -> Optional[str]:
    try:
        head = subprocess.run(
            ["git", "-C", str(project), "rev-parse", "HEAD"],
            capture_output=True,
            text=True,
            check=True,
        ).stdout.strip()
        dirty = subprocess.run(
            ["git", "-C", str(project), "diff-index", "--quiet", "HEAD", "--"],
        ).returncode
        return f"{head}:{'dirty' if dirty else 'clean'}"
    except (subprocess.CalledProcessError, OSError):
        return None


def deny(message: str) -> None:
    print(message, file=sys.stderr)
    sys.exit(2)


def allow_warn(message: str) -> None:
    print(message, file=sys.stderr)
    sys.exit(0)


@dataclass
class VerifyRecord:
    passed: bool
    finished_at: str
    tree_state: str
    commit: str
    rounds: int = 0

    @classmethod
    def from_json(cls, data: dict[str, Any]) -> "VerifyRecord":
        return cls(
            passed=bool(data.get("passed")),
            finished_at=str(data.get("finished_at", "")),
            tree_state=str(data.get("tree_state", data.get("tree_id", ""))),
            commit=str(data.get("commit", "")),
            rounds=int(data.get("rounds", 0)),
        )