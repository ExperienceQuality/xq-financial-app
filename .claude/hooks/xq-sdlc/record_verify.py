#!/usr/bin/env python3
"""Write .xq-sdlc/last-verify.json for the Stop hook. Run by the verify skill (#16, #21)."""
from __future__ import annotations

import argparse
import os
import sys
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from common import FINGERPRINT_UNAVAILABLE, working_tree_state
from gate_state import VERIFY_FILE, now, save_json

RESULTS = ("pass", "fail", "skipped")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    for command in ("build", "lint", "test"):
        parser.add_argument(f"--{command}", choices=RESULTS, required=True)
    parser.add_argument("--rounds", type=int, required=True)
    args = parser.parse_args()

    # Installed at <project>/.claude/hooks/xq-sdlc/
    project = Path(os.environ.get("CLAUDE_PROJECT_DIR") or Path(__file__).resolve().parents[3])
    tree = working_tree_state(project)
    if tree is None or tree == FINGERPRINT_UNAVAILABLE:
        sys.exit("xq-sdlc: git cannot read the working tree; verify result not recorded.")

    commands = {"build": args.build, "lint": args.lint, "test": args.test}
    passed = "fail" not in commands.values()
    save_json(
        project / VERIFY_FILE,
        {
            "passed": passed,
            "finished_at": now(),
            "tree_state": tree,
            "rounds": args.rounds,
            "commands": commands,
        },
    )
    print(f"xq-sdlc: recorded verify {'pass' if passed else 'fail'} in {VERIFY_FILE.as_posix()}")


if __name__ == "__main__":
    main()
