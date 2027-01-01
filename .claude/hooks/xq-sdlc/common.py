"""Shared helpers for xq-sdlc Claude Code hooks."""
from __future__ import annotations

import hashlib
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Any, Optional

FEATURE_SLUG = re.compile(r"^[a-z0-9]+(?:-[a-z0-9]+)*$")
ACTIVE_FEATURE_FILE = Path(".xq-sdlc") / "active-feature"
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


def list_intent_features(project: Path) -> list[str]:
    intent_root = project / "intent"
    if not intent_root.is_dir():
        return []
    return sorted(
        p.name
        for p in intent_root.iterdir()
        if p.is_dir() and not p.name.startswith(".")
    )


def active_feature(project: Path) -> Optional[str]:
    """Slug recorded by the stage skills for this checkout, if any."""
    text = read_file_text(project / ACTIVE_FEATURE_FILE)
    slug = text.strip() if text else ""
    return slug if FEATURE_SLUG.match(slug) else None


def resolve_feature_slug(project: Path) -> Optional[str]:
    """The recorded active feature, else the only feature folder, else unknown."""
    slug = active_feature(project)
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


def project_relative_path(file_path: str, project: Path) -> Optional[str]:
    """Path relative to the project root, or None when it is outside the project."""
    path = Path(normalize_path(file_path))
    if not path.is_absolute():
        path = project / path
    try:
        return path.resolve().relative_to(project.resolve()).as_posix()
    except ValueError:
        return None


def is_known_code_path(rel_path: str) -> bool:
    """True for a project-relative path with a code directory or code extension."""
    if rel_path.startswith(("intent/", ".xq-sdlc/")):
        return False
    if any(marker in f"/{rel_path}/" for marker in CODE_PATH_MARKERS):
        return True
    return Path(rel_path).suffix.lower() in CODE_EXTENSIONS


def is_code_rel_path(rel_path: str) -> bool:
    if rel_path.startswith(("intent/", ".xq-sdlc/")):
        return False
    if is_known_code_path(rel_path):
        return True
    # Default: any non-intent path outside .xq-sdlc is build surface
    return not rel_path.startswith("docs/") and not rel_path.endswith(".md")


def is_code_or_test_path(file_path: str, project: Path) -> bool:
    rel = project_relative_path(file_path, project)
    return is_code_rel_path(rel if rel is not None else normalize_path(file_path))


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


LIST_ITEM_CHECKBOX = re.compile(r"^(\s*(?:[-*+]|\d+[.)])[ \t]+)\[[ xX]\][ \t]+", re.MULTILINE)


def only_plan_checkboxes_changed(path: str, current: Optional[str], new: str) -> bool:
    """True when an edit to plan.md only adds, ticks, or clears list-item checkboxes."""
    if current is None or Path(path).name != "plan.md":
        return False
    return LIST_ITEM_CHECKBOX.sub(r"\1", current) == LIST_ITEM_CHECKBOX.sub(r"\1", new)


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
    if only_plan_checkboxes_changed(display_path, current_content, new_content):
        return None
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


SHELL_SEPARATORS = frozenset({";", "&", "&&", "||", "|", "|&", "(", ")", "\n"})
SHELL_REDIRECTS = frozenset({">", ">>", ">|", "&>", "&>>"})
HEREDOC = re.compile(r"<<-?[ \t]*(['\"]?)([A-Za-z_]\w*)\1")


def strip_heredoc_bodies(command: str) -> str:
    out: list[str] = []
    pending: list[str] = []
    for line in command.split("\n"):
        if pending:
            if line.strip() == pending[0]:
                pending.pop(0)
            continue
        out.append(line)
        pending = [m.group(2) for m in HEREDOC.finditer(line)]
    return "\n".join(out)


QUOTED = re.compile(r"'[^']*'|\"(?:\\\\.|[^\"\\\\])*\"", re.DOTALL)


def mask_quoted_operators(command: str) -> str:
    """Keep quoted characters such as '>' from being read as shell operators."""
    return QUOTED.sub(lambda m: re.sub(r"[();<>|&\n]", "\x01", m.group(0)), command)


def shell_write_targets(command: str, cwd: Path) -> list[Path]:
    """Best-effort: files a command plainly writes (redirect, tee, sed/perl -i, cp, mv)."""
    lexer = shlex.shlex(
        mask_quoted_operators(strip_heredoc_bodies(command)),
        posix=True,
        punctuation_chars="();<>|&\n",
    )
    lexer.whitespace = " \t\r"
    lexer.whitespace_split = True
    lexer.commenters = ""
    try:
        tokens = list(lexer)
    except ValueError:
        return []

    targets: list[Path] = []

    def add(name: str) -> None:
        if name and "$" not in name and "`" not in name:
            targets.append(cwd / name)

    words: list[str] = []

    def finish_command() -> None:
        nonlocal cwd
        while words and re.match(r"^\w+=", words[0]):
            words.pop(0)
        if not words:
            return
        name = Path(words[0]).name
        flags = [w for w in words[1:] if w.startswith("-")]
        args = [w for w in words[1:] if w and not w.startswith("-")]
        in_place = any(re.match(r"^(-[nrEszpl0]*i|--in-place)", f) for f in flags)
        if name == "cd" and len(args) == 1 and "$" not in args[0]:
            cwd = cwd / args[0]
        elif name == "tee":
            for arg in args:
                add(arg)
        elif name in ("sed", "perl") and in_place:
            # The first argument is the script, not a file
            for arg in args[1:]:
                add(arg)
        elif name in ("cp", "mv") and len(args) >= 2:
            dest = args[-1]
            if (cwd / dest).is_dir():
                for src in args[:-1]:
                    add(f"{dest}/{Path(src).name}")
            else:
                add(dest)
            if name == "mv":
                for src in args[:-1]:
                    add(src)

    i = 0
    while i < len(tokens):
        token = tokens[i]
        if token in SHELL_REDIRECTS and i + 1 < len(tokens):
            add(tokens[i + 1])
            i += 2
            continue
        if token in SHELL_SEPARATORS or (token and set(token) <= set(";&|()\n")):
            finish_command()
            words = []
        else:
            words.append(token)
        i += 1
    finish_command()
    return targets


FINGERPRINT_UNAVAILABLE = "unavailable"
# Claude Code writes this itself, for example when a person approves a permission prompt
LOCAL_SETTINGS_FILE = ".claude/settings.local.json"


def working_tree_state(project: Path) -> Optional[str]:
    """Hash of every code file's path, mode, and content, tracked or not.

    Ignored files, docs, and intent/ artifacts do not count. Committing the same
    content does not change the hash. Uses a throwaway index and object store, so the
    repository is not modified. Returns None outside a git repository, and
    FINGERPRINT_UNAVAILABLE when git cannot read the tree.
    """

    def git(*args: str, env: Optional[dict[str, str]] = None) -> bytes:
        return subprocess.run(
            ["git", "-C", str(project), *args],
            capture_output=True,
            check=True,
            env=env,
        ).stdout

    try:
        top = Path(os.fsdecode(git("rev-parse", "--show-toplevel")).rstrip("\n"))
    except (subprocess.CalledProcessError, OSError):
        return None
    try:
        prefix = project.resolve().relative_to(top.resolve()).as_posix()
        prefix = "" if prefix == "." else prefix + "/"
        index = project / os.fsdecode(git("rev-parse", "--git-path", "index")).rstrip("\n")
        objects = project / os.fsdecode(git("rev-parse", "--git-path", "objects")).rstrip("\n")
        with tempfile.TemporaryDirectory(prefix="xq-sdlc-") as tmp:
            tmp_index = Path(tmp) / "index"
            if index.is_file():
                # copy2 keeps the mtime git relies on to spot same-second edits
                shutil.copy2(index, tmp_index)
            tmp_objects = Path(tmp) / "objects"
            tmp_objects.mkdir()
            env = {
                **os.environ,
                "GIT_INDEX_FILE": str(tmp_index),
                "GIT_OBJECT_DIRECTORY": str(tmp_objects),
                "GIT_ALTERNATE_OBJECT_DIRECTORIES": str(objects.resolve()),
            }
            git("add", "-A", "--", ".", env=env)
            listing = git("ls-files", "-s", "-z", "--full-name", env=env)
    except (subprocess.CalledProcessError, OSError, ValueError):
        return FINGERPRINT_UNAVAILABLE

    digest = hashlib.sha256()
    for entry in listing.split(b"\0"):
        if not entry:
            continue
        rel = os.fsdecode(entry.partition(b"\t")[2])[len(prefix):]
        if is_code_rel_path(rel) and rel != LOCAL_SETTINGS_FILE:
            digest.update(entry + b"\0")
    return f"sha256:{digest.hexdigest()}"


def deny(message: str) -> None:
    print(message, file=sys.stderr)
    sys.exit(2)


def allow_warn(event: str, message: str) -> None:
    """Allow, and show the warning to both the person and Claude.

    Claude Code discards stderr from a hook that exits 0, so this uses JSON output.
    """
    print(
        json.dumps(
            {
                "systemMessage": message,
                "hookSpecificOutput": {
                    "hookEventName": event,
                    "additionalContext": message,
                },
            }
        )
    )
    sys.exit(0)
