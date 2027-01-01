---
name: plan
description: Write implementation plan for xq-sdlc from an approved spec — plan.md with ordered steps, files, and verification. Use after Design approval, before build.
---

# plan

Turn an **approved** `spec.md` into `plan.md` that **build** can execute step by step.

Canonical upstream rules: [.claude/xq-sdlc/docs/artifacts.md](../../xq-sdlc/docs/artifacts.md).

## Agent rules (approval)

Set `status` to `draft` or `in-review` only — **never** `approved`. A person approves `plan.md` before treating it as locked (hooks may enforce later; **build** still requires an existing plan).

## Prerequisites

- Feature slug and `intent/<feature-slug>/spec.md` present (cross-repo: sub-spec with `parent:` set).
- **setup** skill has filled `.xq-sdlc/config.yml` commands (for verification ideas).
- Write the feature slug, alone, to `.xq-sdlc/active-feature` (gitignored) so the stage gate checks the right spec.

## Upstream gate (mandatory)

Before writing or updating `plan.md`, verify approvals:

| Feature type | Must be `approved` |
|--------------|-------------------|
| Single-repo | `intent/<slug>/intent.md` and `intent/<slug>/spec.md` |
| Cross-repo (this repo) | Parent intent body, shared spec comment (`<!-- xq-sdlc:spec -->`), and this repo’s `intent/<slug>/spec.md` sub-spec (`parent:` set) |

If any upstream artifact is not `approved`:

1. For cross-repo sub-specs: re-fetch parent intent body and shared spec comment; if **either** is not `approved`, set this repo’s `intent/<slug>/spec.md` to `status: draft` in the same edit (clear approval fields when resetting).
2. For single-repo: if intent is not `approved`, set local `spec.md` to `draft` when cascade applies ([.claude/xq-sdlc/docs/artifacts.md](../../xq-sdlc/docs/artifacts.md)).
3. **Stop** and explain which upstream approval is missing.

Cross-repo sub-spec use requires parent intent **and** shared spec comment both still `approved` — same gate as **spec** sub-spec path.

Read `intent/<feature-slug>/summary.md` first for context.

## Workflow

1. **Read spec** — Extract requirements, acceptance criteria, and out of scope. Ask the person if anything needed for planning is missing.

2. **Template** — `.claude/xq-sdlc/templates/plan.md` → `intent/<feature-slug>/plan.md`:
   - YAML: `feature`, `stage: plan`, `status: draft`.
   - **Ordered steps** — Numbered with a checkbox (`1. [ ] …`), small, each completable and verifiable alone.
   - **Files to change** — Paths (and brief note) grouped by step where helpful.
   - **Verification** — Per step (or group): command from config, automated check, or explicit manual test.

3. **Claude Code** — Use plan mode or extended thinking when the spec is large; keep the written `plan.md` the source of truth for **build**.

4. **Existing plan** — If `plan.md` was `approved` and you change content, set `status: draft` in the same edit.

5. **`summary.md`** — Rewrite four sections; note plan status and that **build** follows `plan.md`.

6. **Handoff** — Set `plan.md` to `status: in-review`. Tell the person they may approve the plan when ready; then run **build**.

## Summary format

`# <feature-slug>: current state` with `Decisions in force`, `Done`, `Open`, `Next` (~40 lines max).

## Out of scope

- Implementing code or tests (**build**).
- Running build/test/lint (**verify**).
- PRs, push, merge.

## Reference

- Downstream: **build** skill (implements `plan.md`, then **verify**)