---
name: build
description: Implement xq-sdlc plan.md — code, tests, tick plan steps, update summary, hand off to verify. Use after plan exists; no PR, push, or merge.
---

# build

Execute `intent/<feature-slug>/plan.md`: implement changes, add or update tests, mark steps complete, update **summary**, then hand off to **verify**.

Work only inside **this** repository.

## Agent rules (approval)

Do not set any stage file to `status: approved`. In an `approved` `plan.md` you may add or tick step checkboxes with the Edit tool and it stays approved; any other change must set `status: draft` in the same edit.

## Prerequisites

- `intent/<feature-slug>/plan.md` exists with ordered steps.
- Read `intent/<feature-slug>/summary.md` first.
- Write the feature slug, alone, to `.xq-sdlc/active-feature` (gitignored) so the stage gate checks the right spec.

## Upstream gate

Before coding, confirm still valid per [.claude/xq-sdlc/docs/artifacts.md](../../xq-sdlc/docs/artifacts.md):

| Check | Action if failed |
|-------|------------------|
| `spec.md` still `approved` | Set spec to `draft`, **stop**, explain upstream |
| Single-repo intent still `approved` | **stop** |
| Cross-repo: parent intent + shared spec comment + this repo’s sub-spec still `approved` | If parent intent or shared spec is not `approved`, set sub-spec to `draft` and **stop** |

If `plan.md` is missing or empty steps, **stop** and ask the person to run **plan**.

## Workflow

1. **Walk the plan** — Follow **Ordered steps** in order. For each step:
   - Implement code per spec and plan.
   - Add or update **tests** for changed behavior (new tests preferred).
   - Record completion in `plan.md` by ticking the step’s checkbox (`1. [x] …`). Put notes in `summary.md`, not in the plan.
   - Run targeted verification from the plan’s **Verification** section when cheap; full gate is **verify**.

2. **Existing tests** — Do **not** edit or delete existing tests merely to make the suite pass. Change existing tests **only** when the **spec** requires different behavior. If you must, document in `summary.md` under **Decisions in force** (what changed and why spec demanded it).

3. **Scope** — Stay within spec and plan; do not expand scope.

4. **`summary.md`** — Rewrite four sections: what was built, which plan steps are done, what remains, **Next: run verify**.

5. **Handoff** — Tell the person to run the **verify** skill (`/verify` or equivalent). Do **not** open PRs, push, or merge (Deploy is out of v1 scope).

## Summary format

`# <feature-slug>: current state` with `Decisions in force`, `Done`, `Open`, `Next`.

## Out of scope

- Full build/lint/test loop (**verify**).
- Weakening tests to get green.
- Git push, PR creation, merge, CI changes.

## Reference

- Downstream: **verify** skill after build