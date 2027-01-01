---
name: setup
description: Configure xq-sdlc in this repo after install.sh — fill build/test/lint in .xq-sdlc/config.yml and add or extend CLAUDE.md. Use when onboarding a repo or when asked to run xq-sdlc setup.
---

# setup

Configure this repository for xq-sdlc **after** `install.sh` has vendored the framework. Do not copy framework files or register hooks; that is the installer's job (#23).

## Prerequisites

Stop and tell the person to run `install.sh` from their xq-sdlc clone if **any** of these are missing:

- `.xq-sdlc/config.yml`
- `intent/` directory
- `.xq-sdlc/VERSION` (installed version marker)

Example:

```sh
/path/to/xq-sdlc/install.sh /path/to/this-repo
```

## Config format

`.xq-sdlc/config.yml` shape (documented in the framework README):

```yaml
commands:
  build: <shell command>
  test: <shell command>
  lint: <shell command>
parent_repo: ExperienceQuality/.github
```

- `commands.build`, `commands.test`, `commands.lint` — used by verify and the stage gate. Use empty strings only when a step truly does not apply; prefer a no-op comment in the summary when skipping one.
- `parent_repo` — GitHub `org/repo` for cross-repo parent issues. Default `ExperienceQuality/.github`; change only when David directs another parent.

On re-run: **do not** overwrite existing non-empty command values or change `parent_repo` without asking the person.

## Workflow

1. **Confirm install** — Check paths above. If missing, explain and exit without creating files.

2. **Inspect the repo** — Look for stack signals and propose commands:
   - `package.json` → npm/pnpm/yarn scripts (`npm run build`, `npm test`, `npm run lint` or project-specific)
   - `pom.xml` / `build.gradle` / `build.gradle.kts` → Maven/Gradle goals
   - `Package.swift` → `swift build`, `swift test`
   - `Cargo.toml`, `go.mod`, `Makefile`, `justfile`, etc. → idiomatic commands
   If unclear, ask the person; do not guess destructive commands.

3. **Confirm with the person** — Present proposed `build`, `test`, and `lint` commands. Wait for approval before writing config.

4. **Update config** — Edit the **existing** `.xq-sdlc/config.yml` in place. Preserve comments and key order where reasonable. Only fill empty values unless the person asked to change them.

5. **CLAUDE.md** — Template path (installed): `.claude/xq-sdlc/templates/CLAUDE.md`
   - If **no** repo-root `CLAUDE.md`: copy template content to `CLAUDE.md` at the repo root (adjust "Project context" as needed).
   - If **`CLAUDE.md` exists**: add an `## xq-sdlc` section (or merge with an existing one) **without** deleting existing content. If an xq-sdlc section already exists, ask before replacing.

6. **GitHub access** — Run `gh auth status` (or equivalent). If auth is missing or the token cannot read `ExperienceQuality/.github`, **warn only** — do not fail setup. Note that cross-repo parent issues may not be visible until auth works.

7. **Summary** — Print what changed (config keys filled, CLAUDE.md created vs extended) and remind the person to commit vendored `.claude/` and `.xq-sdlc/` files if not already committed.

## Out of scope

- Running `install.sh`, modifying CI, or editing framework files under `.claude/skills`, `.claude/hooks/xq-sdlc`, or templates (except reading the CLAUDE template).
- Installing other Claude plugins (may suggest optional plugins in the summary).

## Reference

Artifact layout and approval rules: `docs/artifacts.md` in the xq-sdlc repo, or the consumer’s copy under `.claude/xq-sdlc/templates/` as templates grow.