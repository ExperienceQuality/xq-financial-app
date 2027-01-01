---
name: spec-check
description: Cross-repo gap check — compare approved shared spec on the parent issue to every listed repo’s sub-spec; report gaps, overlaps, mismatches, and approval state. Use after sub-specs are drafted, before cross-repo build.
---

# spec-check

Read the **approved shared spec** on the parent issue and each participating repo’s `intent/<feature-slug>/spec.md` sub-spec. Produce a structured report of gaps, overlaps, mismatches, and approval state. Does not fix files or block builds (stage gate remains per repo).

Canonical markers and repo list rules: [.claude/xq-sdlc/docs/artifacts.md](../../xq-sdlc/docs/artifacts.md).

## Agent rules

- **Never** set `status: approved` on any artifact.
- **Do not** edit parent intent body or the shared spec comment (`<!-- xq-sdlc:spec -->`).
- **Do not** edit sub-spec files; report only.
- Post the report to GitHub only after the person confirms the draft report.

## Prerequisites

- `.xq-sdlc/config.yml` with `parent_repo` (default `ExperienceQuality/.github`).
- Parent issue number or URL (from person or `intent/<slug>/summary.md`).

## Step 1 — Parent issue and shared spec

1. Fetch the parent issue from `parent_repo`.
2. Parse leading YAML on the issue body: `feature` (slug), `repos`, `status`.
3. List **all** issue comments (paginate until complete).
4. Find the comment whose **first line** is exactly `<!-- xq-sdlc:spec -->`.
   - Missing → **stop** and say the shared spec comment is missing.
   - Duplicate markers → **stop** and ask David to resolve.
5. Parse YAML on that comment. If `status` is not `approved`, **stop** and say the shared spec must be approved before spec-check (approved parent intent alone is not enough).

Use the body of the approved shared spec comment as the baseline for comparison. Use **only** repos in the parent intent `repos` list — never infer participants.

## Step 2 — Load sub-specs

For each `owner/repo` in the parent `repos` list:

| Source | Order |
|--------|--------|
| Local checkout | If the person names a path or you have the repo open as workspace, read `intent/<feature-slug>/spec.md` from disk. |
| GitHub | Otherwise `GET` `intent/<feature-slug>/spec.md` on the default branch via GitHub API (or path the person specifies). |

On read failure (404, auth, network): record **cannot read** for that repo in the report — do not skip silently.

For each file found, parse frontmatter: `status`, `parent` (must reference parent issue), and body sections.

## Step 3 — Analyze

Build a report with these sections:

### Gaps

- Requirements or acceptance criteria in the **approved shared spec** that no sub-spec covers.
- Repos in the parent `repos` list with **missing** `intent/<slug>/spec.md`.

### Overlaps

- Work or ownership claimed by more than one sub-spec (duplicate scope, conflicting “this repo owns” statements).

### Mismatches

- Sub-spec content that **contradicts** the approved shared spec.
- Interfaces or contracts where two repos’ sub-specs disagree (API shape, sequencing, ownership).
- Sub-spec `parent:` link wrong or missing parent reference.

### Approval state

- Per repo: sub-spec `status` (`draft`, `in-review`, `approved`, or missing).
- Call out repos not yet `approved` before planning.

Keep the report factual and cite repo + section headings where possible.

## Step 4 — Draft and confirm

Show the full report to the person in the session. Ask them to confirm before posting to GitHub or updating the parent summary comment.

**Wait** for confirmation.

## Step 5 — Publish

1. **Ordinary comment on parent issue** — Post the report as a **new** comment whose first line is **not** `<!-- xq-sdlc:spec -->` or `<!-- xq-sdlc:summary -->` (e.g. title line `## Spec-check report (<date>)` then body). Use issue comment API / `gh issue comment`.

2. **Parent summary comment** — Find the comment whose first line is `<!-- xq-sdlc:summary -->` (exactly one; duplicates → stop). Edit **in place**: add or update a bullet under **Open** or **Done** pointing to the spec-check report (date + one-line outcome, e.g. “spec-check: 2 gaps, 0 overlaps — see comment below”). Do **not** change intent body or shared spec comment.

If GitHub post fails, save the report to `intent/<feature-slug>/draft-spec-check-report.md` and explain how to post manually.

## Out of scope

- Auto-fixing sub-specs or shared spec.
- Setting any artifact to `approved`.
- Running **plan** or **build**.

## Reference

- After **spec** sub-spec path; before per-repo **plan** when coordination matters.
- Parent list is authoritative for which repos are checked.