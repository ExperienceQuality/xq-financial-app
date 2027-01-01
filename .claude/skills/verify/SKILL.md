---
name: verify
description: Run xq-sdlc build, lint, and test from .xq-sdlc/config.yml — fix failures up to 5 rounds, record durations in summary. Use after build before opening a PR.
---

# verify

Prove the feature work by running the repo’s **build**, **lint**, and **test** commands from config. Fix failures in a bounded loop; record results in **summary**.

Stage gate (when shipped) expects all three to pass before work is reported done.

## Agent rules (approval)

Do not set stage artifacts to `approved`. Do **not** weaken, skip, or delete existing tests to force a pass. If a failure looks like a bad test, **stop** and report to the person with evidence.

## Prerequisites

- **setup** skill has filled `.xq-sdlc/config.yml` (`commands.build`, `commands.test`, `commands.lint`).
- Feature slug known; read `intent/<feature-slug>/summary.md` and recent **build** notes.

## Config

Read `.xq-sdlc/config.yml`:

```yaml
commands:
  build: <shell command>
  test: <shell command>
  lint: <shell command>
```

Use **only** these commands (no ad-hoc substitutes). If a command is an empty string, note “skipped” in the report with reason from setup/summary; still run the others.

## Verify loop

**Order each round:** `build` → `lint` → `test` (issue #16).

**Round limit:** **5** rounds total. One round = run all three (or skip empty) and attempt fixes before the next round.

For each command execution:

1. Record **start/end** time (wall clock).
2. Capture exit code and concise log tail on failure.
3. If duration **> ~2 minutes**, warn the person in the report output.

On failure:

- Diagnose and fix **product code** or **new tests** you added in **build**.
- Do not edit unrelated tests unless spec-required (same rule as **build**); otherwise escalate.
- After fixes, start the next **round** from `build` again.

If after **5** rounds any command still fails, **stop**, print remaining failures, and update **summary** with blockers. Do not claim verify passed.

## Record for the Stop hook (#21)

After the final round, record the result with the installed script. Do not write the file by hand:

```sh
python3 .claude/hooks/xq-sdlc/record_verify.py --build pass --lint pass --test pass --rounds 1
```

- Each result is `pass`, `fail`, or `skipped` (empty command in config). Any `fail` records the run as failed.
- The script writes `.xq-sdlc/last-verify.json` (gitignored) with a hash of the code. Any later code change, including a new file, makes the record stale; committing the same code does not.
- Run it straight after the last round, before any further code edit.
- If it reports that git cannot read the working tree, tell the person; nothing was recorded.

The stage-gate **Stop** hook reads this file; do not skip recording when verify finishes.

## Report (stdout / handoff message)

Short structured report:

| Command | Result | Duration | Notes |
|---------|--------|----------|-------|
| build | pass/fail | e.g. 12s | fixes made |
| lint | pass/fail | … | … |
| test | pass/fail | … | … |

Include round count and total wall time.

## `summary.md`

Under **Done** or **Decisions in force**, record verify outcome: date, pass/fail per command, durations, rounds used, and any unfixed failures. Set **Next** to “open PR” or “fix verify blockers” as appropriate.

## Out of scope

- Changing commands in config (use **setup**).
- CI integration, push, PR, merge.

## Reference

- Config format: **setup** skill; artifacts: [.claude/xq-sdlc/docs/artifacts.md](../../xq-sdlc/docs/artifacts.md)