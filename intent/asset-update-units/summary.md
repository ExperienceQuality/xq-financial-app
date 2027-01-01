# asset-update-units: current state

## Decisions in force

- Remove "Add Units" and "Subtract Units" from the UI and `FinanceCore`.
- "Update Units" sets the asset's absolute unit count (not a delta).
- New count: 0 and decimals allowed; negative, empty, non-numeric rejected.
- Remove transaction history. A schema 3 to 4 migration keeps current counts.
- Single-repo feature (this repo only).

## Done

- `intent.md` approved (David, 1 Jan 2027).
- `spec.md` approved (David, 1 Jan 2027).
- `plan.md` drafted (`in-review`): 3 waves, lanes A–E parallel, then integrate and verify.

## Open

- Plan approval.
- Branch `feat/asset-update-units` not yet created. No code written.

## Next

- A person reviews `plan.md` and records approval in its frontmatter.
- Then run the **build** skill (creates the branch, runs lanes A–E, then verify).
