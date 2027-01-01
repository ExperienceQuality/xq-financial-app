---
name: intent
description: Draft feature intent for xq-sdlc — ask which repos are touched, then single-repo intent.md and summary.md or cross-repo parent issue in parent_repo. Use at the start of Plan when turning an idea into an approved intent.
---

# intent

Turn a feature idea into an **intent** artifact. Always discover repo scope from the person first; never guess participating repos.

Canonical paths, approval rules, and cross-repo parent issues: [.claude/xq-sdlc/docs/artifacts.md](../../xq-sdlc/docs/artifacts.md).

## Agent rules (approval)

You may set artifact `status` to `draft` or `in-review` only — **never** `status: approved`. When handing off, tell the person to set `status: approved` and fill `approved_by` / `approved_at` if they agree.

## Prerequisites

Stop and tell the person to run `install.sh` and the **setup** skill if missing:

- `.xq-sdlc/config.yml`
- `intent/` directory
- `.xq-sdlc/VERSION`

## Step 1 — Repo scope (mandatory, every time)

Ask exactly:

> Which repos does this feature touch?

**Wait** for the person’s answer. Do not draft files, infer repos from the idea, or continue until they respond.

| Answer | Path |
|--------|------|
| **Only this repo** (one repo named, or clearly “this repo only”) | [Single-repo workflow](#single-repo-workflow) below |
| **Two or more repos** | [Cross-repo workflow](#cross-repo-workflow) below |

If the answer is ambiguous (e.g. “maybe two repos”), ask a short follow-up until the list is explicit.

## Single-repo workflow

1. **Feature slug** — Agree a **kebab-case** slug with the person (or derive from the idea and confirm). The slug must match the folder `intent/<feature-slug>/` and frontmatter `feature:` on all stage files.

   Record the slug as the active feature: write it, alone, to `.xq-sdlc/active-feature` (gitignored). The stage gate checks that feature’s spec.

2. **Clarifying questions** — If problem, outcome, or constraints are unclear, ask before writing.

3. **Template** — Read `.claude/xq-sdlc/templates/intent.md` (installed from xq-sdlc `templates/intent.md`). Create or update `intent/<feature-slug>/intent.md`:
   - YAML: `feature`, `stage: design`, `status: draft` (never `approved`).
   - Fill sections: Problem, Who is affected, Desired outcome, Constraints, Open questions.
   - If the folder already exists, **merge** updates; do not discard prior decisions without the person’s direction. If existing content was `approved` and you change body text, set `status: draft` in the same edit (approval lock).

4. **`summary.md`** — Create or rewrite `intent/<feature-slug>/summary.md` with **no** approval frontmatter. Use exactly four level-2 sections in order (see [Summary format](#summary-format)).

5. **Handoff** — Set `intent.md` to `status: in-review`. Explain that a **person** must review and set `status: approved` with `approved_by` and `approved_at` before the **spec** skill runs.

6. **Exploration** — For open-ended product or UX exploration before intent is stable, prefer Anthropic’s **feature-dev** plugin (`feature-dev`) instead of expanding this skill; return here to capture the result in `intent.md`.

## Cross-repo workflow

Do **not** create `intent.md` on disk for cross-repo features (intent lives on the parent issue body per [.claude/xq-sdlc/docs/artifacts.md](../../xq-sdlc/docs/artifacts.md)). Do **not** create or edit the shared spec comment (`<!-- xq-sdlc:spec -->`); the **spec** skill writes that after parent intent is approved.

Use the **exact** repo list from Step 1 only — never infer, add, or reorder repos. If updating an existing parent issue, keep the same slug and repo list unless the person directs otherwise.

### 1 — Collect content

- **Feature slug** — kebab-case; same slug in every participating repo’s `intent/<feature-slug>/` paths. Write it, alone, to `.xq-sdlc/active-feature` in the current repo.
- **Repo list** — copy verbatim from the person’s answer (e.g. `ExperienceQuality/xq-sdlc`).
- **Intent narrative** — enough to fill Problem, Who is affected, Desired outcome, Constraints, Open questions.
- **Parent issue** — if continuing an existing feature, get the parent issue number or URL from the person or from `summary.md`; otherwise you will create a new issue after confirmation.

### 2 — Draft parent issue body

Read `.claude/xq-sdlc/templates/parent-issue.md`. Produce the issue **body** (intent only):

- YAML: `feature`, `repos` (exact list), `status: draft` (never `approved` — only David sets `approved` on parent intent).
- Markdown sections from the template; no spec text, no summary sections in the body.

### 3 — Draft initial summary comment

Read `.claude/xq-sdlc/templates/parent-summary-comment.md`. Produce comment text whose **first line** is exactly:

```text
<!-- xq-sdlc:summary -->
```

Then the four sections for the **whole feature** (`# <feature-slug>: current state`, `Decisions in force`, `Done`, `Open`, `Next`). No approval YAML on the summary.

### 4 — Show drafts and wait

Present both drafts to the person. Ask them to confirm before anything is posted to GitHub, or whether they prefer file-only drafts.

**Wait** for explicit confirmation. Do not create the issue, post comments, or push remote file changes until they agree (or ask for file-only output).

### 5 — Publish to `parent_repo`

Read `parent_repo` from `.xq-sdlc/config.yml` (default `ExperienceQuality/.github`). Use GitHub CLI (`gh`) or GitHub MCP tools.

| Action | Rule |
|--------|------|
| **New parent issue** | Create issue in `parent_repo` with the drafted body only (intent + YAML). Record issue number `N` and URL. |
| **Existing parent issue** | Update issue body by number only if the person confirmed edit; if body was `approved`, reset `status: draft` in the same edit when content changes. |
| **Summary comment** | Post one new comment with the drafted summary (marker first line). If a summary comment already exists, **edit in place** by comment ID per [Finding comments](../../xq-sdlc/docs/artifacts.md#finding-and-editing-comments-skills); duplicate markers → **stop** and ask David to resolve. |

**Failure handling**

- If issue creation **and** comment post both fail (auth, network, permissions): write drafts under `intent/<feature-slug>/`:
  - `draft-parent-issue-body.md` — body only, ready to paste.
  - `draft-parent-summary-comment.md` — full comment text including marker.
  Explain that the person can create/post manually or fix access and re-run.
- If the issue was **created** but posting the summary comment **failed**: tell the person the issue URL and number; do **not** create a second issue. Leave `draft-parent-summary-comment.md` and instructions to post or re-run summary step only.

Do **not** write `<!-- xq-sdlc:spec -->` in this skill.

### 6 — Per-repo `summary.md`

For **each** repo in the parent intent list, ensure `intent/<feature-slug>/summary.md` exists with **no** approval frontmatter and a link to `ExperienceQuality/.github#N` (or full issue URL) in **Decisions in force** or **Open**.

| Repo | How |
|------|-----|
| **Current repo** (skill workspace) | Create or rewrite `intent/<feature-slug>/summary.md` locally. |
| **Other listed repos** | Prefer a local checkout if the person points to one; else read/create `intent/<feature-slug>/summary.md` via GitHub API on that repo. On read/write failure, record the repo in **Open** on this repo’s `summary.md` and tell the person that repo still needs a summary file. |

Use the [summary format](#summary-format); cover **only that repo’s slice** of the feature.

### 7 — Handoff

Set parent intent YAML to `status: in-review` on the issue body when the person is ready for review (you may draft that edit; never set `approved`). Tell them **David** must set `status: approved` with `approved_by` / `approved_at` on the parent body before the **spec** skill writes the shared spec comment.

## Summary format

```markdown
# <feature-slug>: current state

## Decisions in force

## Done

## Open

## Next
```

Keep under ~40 lines total. Update **Decisions in force** and **Next** when handing off (e.g. “awaiting parent intent approval”, “parent: ExperienceQuality/.github#N”).

## Out of scope

- Writing `spec.md`, `plan.md`, or code.
- Shared spec comments, sub-specs, or **spec-check** (other skills).
- Editing files in `ExperienceQuality/.github` except via GitHub issue/comment APIs on `parent_repo`.
- Setting `status: approved` on any artifact.

## Reference

- Templates: `.claude/xq-sdlc/templates/intent.md`, `parent-issue.md`
- Downstream: **spec** skill after intent is `approved`