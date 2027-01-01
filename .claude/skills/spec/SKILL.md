---
name: spec
description: Draft feature spec for xq-sdlc from approved intent — single-repo spec.md, cross-repo shared spec comment, or per-repo sub-specs after shared spec approval. Use in Design after intent approval, before plan.
---

# spec

Turn **approved** intent into a **spec** (single-repo file or cross-repo shared spec comment). Downstream **plan** needs an approved spec.

Canonical rules: [.claude/xq-sdlc/docs/artifacts.md](../../xq-sdlc/docs/artifacts.md) (parent comment markers, cascade, upstream checks).

## Agent rules (approval)

Set `status` to `draft` or `in-review` only — **never** `approved`. On cross-repo shared spec, only David sets `approved` on the comment YAML. Tell the approver how to edit and approve.

## Prerequisites

- Install + **setup** skill completed (`.xq-sdlc/config.yml`, `intent/`).
- Know the **feature slug** and whether the feature is single-repo or cross-repo (from intent or the person).
- Write the feature slug, alone, to `.xq-sdlc/active-feature` (gitignored) so the stage gate checks the right spec.

## Choose path

Ask the person if unclear.

| Signal | Path |
|--------|------|
| `intent/<slug>/intent.md` exists, no `parent` on future spec | [Single-repo](#single-repo) |
| Cross-repo; shared spec comment missing, draft, or person wants shared spec | [Cross-repo shared spec](#cross-repo-shared-spec) |
| Cross-repo; shared spec comment `status: approved`; person wants per-repo sub-specs | [Cross-repo sub-specs](#cross-repo-sub-specs) |
| No local `intent.md`; parent lists this repo | Usually shared spec first, then sub-specs after shared spec approval |

## Single-repo

1. **Upstream** — Read `intent/<feature-slug>/intent.md`. Parse YAML `status`.
   - If not `approved`, **stop** and explain that intent must be `approved` (with `approved_by` / `approved_at`) before spec work.
   - If intent is `draft` or `in-review`, **stop** with the same message.

2. **Template** — `.claude/xq-sdlc/templates/spec.md` → `intent/<feature-slug>/spec.md`:
   - `feature`, `stage: design`, `status: draft`.
   - Requirements, Design, Acceptance criteria, Out of scope — concrete enough for **plan** to break into steps.

3. **Existing spec** — If `spec.md` exists and was `approved`, any content edit must set `status: draft` in the same edit.

4. **`summary.md`** — Rewrite per [summary format](#summary-format) for this repo.

5. **Handoff** — Set `spec.md` to `status: in-review`. Ask a **person** to set `status: approved` when satisfied.

## Cross-repo shared spec

Parent intent must be `approved` before drafting the shared spec. Sub-spec files are **not** written in this path.

1. **Config** — Read `parent_repo` from `.xq-sdlc/config.yml`. Resolve parent issue (number or URL from person / `summary.md`).

2. **Parent intent** — Fetch issue body from `parent_repo`. Parse leading YAML: `feature`, `repos`, `status`.
   - If `status` is not `approved`, **stop** and explain parent intent must be approved first.
   - Use **only** repos listed in parent intent; never add or infer repos.

3. **GitHub comments** — List **all** comments on the parent issue (paginate until complete). For each marker, exactly one comment must exist ([.claude/xq-sdlc/docs/artifacts.md](../../xq-sdlc/docs/artifacts.md)):
   - `<!-- xq-sdlc:spec -->` — shared spec
   - `<!-- xq-sdlc:summary -->` — whole-feature summary  
   If duplicate markers, **stop** and ask David to resolve.

4. **Shared spec comment** — Template: `.claude/xq-sdlc/templates/parent-spec-comment.md`.
   - If no spec comment: create comment whose **first line** is exactly `<!-- xq-sdlc:spec -->`, then YAML + body, `status: draft`.
   - If exists: edit **in place** by comment ID; keep marker as first line.
   - If existing shared spec was `approved` and you change content, set `status: draft` in the same edit.
   - Write cross-repo requirements, design, acceptance criteria, out of scope.

5. **Parent summary comment** — Create or rewrite the comment starting with `<!-- xq-sdlc:summary -->` using `.claude/xq-sdlc/templates/parent-summary-comment.md` (four sections for the **whole feature**). **Do not** change the intent issue body.

6. **Local summary** — Update `intent/<feature-slug>/summary.md` for this repo’s slice; link parent issue.

7. **Handoff** — Set shared spec YAML to `status: in-review`. Tell **David** to approve by editing that comment (`status: approved`, `approved_by`, `approved_at`).

If the person asks for per-repo `spec.md` sub-specs before shared spec is `approved`, **stop** and explain they must approve the shared spec comment first, then re-run this skill on the [sub-spec path](#cross-repo-sub-specs).

## Cross-repo sub-specs

Run only when the **shared spec comment** (`<!-- xq-sdlc:spec -->`) has YAML `status: approved`. An approved parent intent alone is **not** enough.

### Upstream gate (mandatory before read or write)

Fetch parent issue body and list all comments. Verify:

| Upstream | Required |
|----------|----------|
| Parent intent body YAML | `status: approved` |
| Shared spec comment YAML | `status: approved` |

If either is not `approved`:

1. If this repo has `intent/<slug>/spec.md` with `parent:` set, set its YAML `status: draft` in the same edit (clear `approved_by` / `approved_at` when resetting).
2. **Stop** and explain which upstream approval failed (intent, shared spec, or both).

This gate applies whenever this skill (or **plan** / **build**) uses a sub-spec — repeat the check at the start of the run.

### Write sub-specs

1. **Parent context** — From parent body: `feature` slug, `repos` list, issue number `N`. From approved shared spec comment: cross-repo requirements and contracts to slice per repo.

2. **For each repo** in the parent intent `repos` list (not only the current repo):
   - Path: `intent/<feature-slug>/spec.md`
   - Template: `.claude/xq-sdlc/templates/sub-spec.md`
   - Frontmatter: `feature`, `stage: design`, `status: draft`, `parent: ExperienceQuality/.github#N` (use actual `parent_repo` from config + issue number).
   - Body: **this repo’s scope** only; repo-specific requirements, design, acceptance criteria, out of scope; state **expectations from other repos** (interfaces, sequencing) without duplicating the full shared spec.
   - Never set sub-spec `status: approved` — a person approves each file locally.

3. **Where to write**

   | Repo | How |
   |------|-----|
   | Current workspace | Create or update `intent/<feature-slug>/spec.md` on disk. |
   | Other listed repos | GitHub API file API, or local checkout if the person provides a path. On failure, **stop** for that repo with a clear error (do not skip silently). |

4. **Existing sub-spec** — If content was `approved` and you change body text, set `status: draft` in the same edit.

5. **`summary.md`** — Update this repo’s `intent/<feature-slug>/summary.md` (four sections). Note sub-spec draft / in-review and link parent issue.

6. **Handoff** — Set each sub-spec you wrote to `status: in-review` when ready. Tell the person to approve each repo’s `spec.md` before **plan** in that repo.

Suggest **spec-check** after all sub-specs are drafted (and optionally after approvals) to find gaps and overlaps across repos.

## Upstream re-check (single-repo and shared spec)

Before writing shared spec or single-repo spec, if intent (file or parent body) is no longer `approved`, set local `spec.md` to `draft` if present, explain cascade, and **stop**.

## Summary format

Same four sections as [.claude/xq-sdlc/docs/artifacts.md](../../xq-sdlc/docs/artifacts.md): `# <feature-slug>: current state`, then `Decisions in force`, `Done`, `Open`, `Next`.

## Out of scope

- Cross-repo gap/overlap report (**spec-check** skill).
- Setting `status: approved` anywhere (including sub-specs and shared spec comment).
- Hooks, plan, build, verify.

## Reference

- Downstream: **plan** after this repo’s `spec.md` (or sub-spec) is `approved`; **spec-check** optional before plan across repos