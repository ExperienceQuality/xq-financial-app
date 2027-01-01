# v1 artifacts and approval signal

This document is the canonical design for stage artifacts, the approval signal, and how cross-repo features tie to a parent issue. Later issues (templates, skills, hooks) implement behavior defined here; each rule below is written so a checker can validate it mechanically.

## File layout (per repo)

Every feature’s stage files live under a single folder keyed by **feature slug**:

```
intent/<feature-slug>/
  intent.md      # single-repo features only
  spec.md        # spec, or sub-spec for a cross-repo feature
  plan.md
  summary.md     # current-state summary for this repo’s part
.xq-sdlc/
  config.yml     # repo settings written by the setup skill
  active-feature # slug being worked on in this checkout (local, gitignored)
```

| Path | When present |
|------|----------------|
| `intent/<feature-slug>/intent.md` | **Single-repo features only.** Cross-repo features put intent on the parent issue body (see [Parent issue artifacts](#parent-issue-artifacts)). |
| `intent/<feature-slug>/spec.md` | Always for work in this repo: full **spec** (single-repo) or **sub-spec** (cross-repo, with `parent` set). |
| `intent/<feature-slug>/plan.md` | When planning has started. |
| `intent/<feature-slug>/summary.md` | Always maintained for this repo’s slice of the feature. |
| `.xq-sdlc/config.yml` | After setup; not feature-specific. |

### Feature slug

- **Format:** lowercase **kebab-case** (e.g. `artifacts-doc`, `approval-lock`).
- **Cross-repo:** Every participating repo uses the **same** slug, taken from the parent issue’s intent YAML (`feature` field).
- **Naming:** The slug identifies the feature in paths, frontmatter, and links; it must not change after creation without an explicit migration (out of scope for v1).

### Cross-repo `parent` link

For a sub-spec in a repo that is part of a cross-repo feature, frontmatter includes:

```text
parent: ExperienceQuality/.github#<issue-number>
```

**Machine check:** If `parent` is non-empty, `spec.md` is a sub-spec; the intent for that feature must not exist as `intent.md` in that repo (intent lives on the parent issue). If `parent` is empty and `intent.md` exists, treat as single-repo.

---

## YAML frontmatter (stage files)

These keys apply to `intent.md`, `spec.md`, and `plan.md` (and the same logical fields on parent-issue intent/spec surfaces where noted).

```yaml
---
feature: <feature-slug>
stage: plan | design | build
status: draft | in-review | approved
approved_by:            # GitHub login of the person who approved (required when status is approved)
approved_at:            # ISO 8601 date-time (required when status is approved)
parent:                 # cross-repo sub-spec only: ExperienceQuality/.github#<number>
---
```

| Field | Rules |
|-------|--------|
| `feature` | Required. Must equal `<feature-slug>` in the path `intent/<feature-slug>/`. |
| `stage` | Required. One of `plan`, `design`, `build`. |
| `status` | Required. One of `draft`, `in-review`, `approved` (see [Approval signal](#approval-signal)). |
| `approved_by` | Required iff `status: approved`. GitHub login of the human who approved. |
| `approved_at` | Required iff `status: approved`. ISO 8601 date-time. |
| `parent` | Optional. Set only on cross-repo `spec.md` (sub-spec). |

`summary.md` has **no** approval frontmatter; skills rewrite it freely.

---

## Approval signal

### Definition

A stage artifact is **approved** if and only if its `status` field equals `approved`.

Allowed values for `status`:

| Value | Meaning |
|-------|---------|
| `draft` | Work in progress; not ready for downstream consumption. |
| `in-review` | Ready for a person to review (skills may set this when handing off). |
| `approved` | A person has approved the **current** content. |

### Who may set `status`

| Actor | May set |
|-------|---------|
| **Person** (human via editor or GitHub UI) | `draft`, `in-review`, or `approved` (subject to role rules below). |
| **Skills / agents (including Claude)** | `draft` or `in-review` only — **never** `approved`. |

**Parent issue (cross-repo):** Only **David** may set `status: approved` on the parent intent body YAML and on the shared spec comment YAML. (Other repos’ stage files follow “person” as any authorized human approver for that repo; the lock still blocks agents from setting `approved`.)

When a person sets `status: approved`, they must set `approved_by` and `approved_at` in the same edit.

### Reset when approved content changes

If an artifact is currently `approved` and its **content** changes (any edit that is not solely reverting status/metadata per below), then in the **same edit** `status` must become `draft` (and `approved_by` / `approved_at` should be cleared or updated consistently).

**Machine check (files):** For a file whose previous revision had `status: approved`, a new revision is valid only if either (a) content is unchanged and `status` remains `approved`, or (b) content changed and `status` is `draft`, or (c) the only change is setting status to `draft` without other content changes, or (d) the file is `plan.md` and only list-item checkboxes changed.

### Approval lock ([#24](https://github.com/ExperienceQuality/xq-sdlc/issues/24))

The approval lock hook enforces guardrails (not cryptographic proof of identity; see #24 *Known limitations*):

1. **Agents cannot approve:** Blocks any change where a skill/agent sets `status: approved` (including on parent issue intent body and shared spec comment).
2. **Approved files cannot be silently edited:** Blocks any edit to a file (or parent intent body / shared spec comment) that is currently `approved` unless that same edit sets `status` back to `draft`.

An approved value is treated as a **person’s approval of the current content**; bypassing reset-by-edit is not allowed.

**Exception, step progress:** in an approved `plan.md`, an edit that only adds, ticks, or clears list-item checkboxes (`1. [x] …`) is allowed and the plan stays approved. It records progress, not a change to the plan.

---

## Current-state summary (`summary.md`)

Per-repo file: `intent/<feature-slug>/summary.md`.

**Structure** (four sections; keep total length under ~40 lines):

```markdown
# <feature-slug>: current state

## Decisions in force

## Done

## Open

## Next
```

| Rule | Detail |
|------|--------|
| No approval | `summary.md` has no `status` / approval frontmatter. |
| Rewrite | Every skill updates the summary when it finishes relevant work. |
| Read model | New sessions read the summary first; full history (git log, issue comments) only when the summary is insufficient. |
| Cross-repo | Parent issue [summary comment](#summary-comment) holds the **whole-feature** four sections; each repo’s `summary.md` covers **only that repo’s part** and should link to the parent issue. |

**Machine check:** `summary.md` must contain exactly these four level-2 headings in order: `Decisions in force`, `Done`, `Open`, `Next`, preceded by a single level-1 title matching `# <feature-slug>: current state`.

---

## Parent issue artifacts

Cross-repo features use a **parent issue** in `ExperienceQuality/.github`. Three surfaces are separate artifacts:

| Artifact | Location | Approval |
|----------|-----------|----------|
| Intent | Issue **body** | YAML `status` on body; only David sets `approved` |
| Shared spec | **Comment** with marker | YAML `status` in comment; only David sets `approved` |
| Summary | **Comment** with marker | **No** approval status |

Sub-specs in each repo (`intent/<slug>/spec.md`) require the **shared spec comment** to be `approved` before they are written or used (#18). The **spec** skill (#14) writes the shared spec comment only from an **approved** parent intent.

### Intent (issue body)

- **Content:** Intent only (no shared spec body, no summary sections).
- **YAML block:** At the start of the body, a YAML block includes at least:
  - `feature`: feature slug
  - repo list (repos participating)
  - `status`: `draft` | `in-review` | `approved`
- **Approval:** Same rules as stage files: only David sets `approved`; editing approved intent body without resetting status is blocked by the approval lock; approved edits must set `status` back to `draft` in the same edit.

### Shared spec comment

- **Marker:** First line of the comment must be exactly:

  ```text
  <!-- xq-sdlc:spec -->
  ```

- **Immediately after the marker:** A YAML block with `status: draft | in-review | approved` (and fields needed for approval when approved).
- **Uniqueness:** Exactly **one** comment per parent issue with this marker.
- **Approval:** Only David sets `approved`. The issue body does **not** carry the spec’s approval.
- **Reset:** Editing an approved spec comment without setting `status` back to `draft` in the same edit is blocked.

### Summary comment

- **Marker:** First line must be exactly:

  ```text
  <!-- xq-sdlc:summary -->
  ```

- **Body:** The same four sections as `summary.md` for the **entire feature**.
- **No approval:** No `status` field; skills may rewrite freely.
- **Isolation:** Updating the summary comment must not change intent body or its approval.
- **Uniqueness:** Exactly **one** comment per parent issue with this marker.

### Finding and editing comments (skills)

1. List **all** comments on the parent issue (follow GitHub pagination until complete).
2. Select the comment whose **first line** is exactly `<!-- xq-sdlc:spec -->` or `<!-- xq-sdlc:summary -->`.
3. Edit that comment **in place** by comment ID; keep the marker as the first line.
4. If **more than one** comment shares the same marker, the skill **stops** and asks David to resolve duplicates.
5. Other comments (e.g. gap-check reports) must **not** start with either marker.

**Machine check:** For a given marker, `count(comments where first_line == marker) == 1`.

The approval lock applies approval and reset rules to intent body and spec comment on a **best-effort** basis (#24).

---

## Cascade when intent returns to draft

When intent is no longer `approved` (set to `draft` or `in-review`), downstream specs must be invalidated.

### Cross-repo

When the **parent intent body** goes to `draft` or `in-review`:

- The **shared spec comment** `status` goes to `draft`.
- Every per-repo **sub-spec** `intent/<slug>/spec.md` in each listed repo goes to `draft`.
- All must be re-approved after intent is `approved` again.

### Single-repo

When `intent/<slug>/intent.md` goes to `draft` or `in-review`:

- That feature’s `intent/<slug>/spec.md` goes to `draft`.

### Application

- The skill that changes the intent applies the cascade **in the same run** where it can: shared spec comment, and `spec.md` in the **current** repo.
- It records in the parent **summary comment** which repos’ sub-specs still need resetting if it could not reach them directly.

### Upstream check (before using specs)

Before any skill uses a spec or sub-spec (planning, building, writing sub-specs), it verifies every **upstream** approval is still `approved`:

| Artifact being used | Upstream must be `approved` |
|---------------------|-----------------------------|
| Shared spec (write/use) | Parent intent body |
| Sub-spec `spec.md` | Parent intent **and** shared spec comment |
| `plan.md` / build | Intent (+ shared spec for cross-repo) and this repo’s `spec.md` |

If upstream is not `approved`, the skill sets the local spec/sub-spec to `draft`, explains why, and **stops**. This covers repos the cascade could not update directly.

**Machine check (cascade):** If intent `status` ∈ {`draft`, `in-review`}, then shared spec comment `status` = `draft` and all related `spec.md` files must have `status` = `draft` before downstream skills proceed (or the skill must fail the upstream check).

---

## Stage workflow reference (v1)

| Stage file | Typical `stage` value | Notes |
|------------|----------------------|--------|
| `intent.md` / parent body | `design` (intent) | Single-repo only on disk. |
| `spec.md` | `design` | Sub-spec when `parent` is set. |
| `plan.md` | `plan` | After spec(s) approved. |

Exact stage values for each template are fixed in the template issue; frontmatter must use only `plan`, `design`, or `build`.

---

## Related issues

| Issue | Topic |
|-------|--------|
| [#8](https://github.com/ExperienceQuality/xq-sdlc/issues/8) | This design |
| [#14](https://github.com/ExperienceQuality/xq-sdlc/issues/14) | Spec skill → shared spec comment |
| [#18](https://github.com/ExperienceQuality/xq-sdlc/issues/18) | Per-repo sub-specs |
| [#24](https://github.com/ExperienceQuality/xq-sdlc/issues/24) | Approval lock hook |

---

## Changelog

| Date | Change |
|------|--------|
| 2026-12-30 | Initial canonical design per #8; reflects David’s decisions on approval lock, parent comment structure, and intent→draft cascade. |
| 2026-12-30 | Approval-lock reset on approved edits: `status` must be `draft` only (#8 AC #3, #24); not `in-review`. |
| 2027-01-01 | Step checkboxes may change in an approved `plan.md`; `.xq-sdlc/active-feature` names the feature the stage gate checks. |
