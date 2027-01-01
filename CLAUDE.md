# CLAUDE.md

## xq-sdlc

Keep this section short. Update it when repo layout or commands change.

### Repo map

- `App/` — SwiftUI iOS app (MVVM-C; coordinators in `App/Coordination/`, theme in `App/Theme/`)
- `AppTests/` — app unit tests (scheme `ios-xq-finance-app`)
- `AppUITests/` — simulator UI tests (scheme `ios-xq-finance-app-ui-tests`)
- `FinanceCore/`, `FitnessCore/` — local Swift packages with their own test suites
- `scripts/` — build, test, lint and architecture-check scripts
- `xq-brand/` — brand kit (see the XQ brand section above)
- `intent/` — xq-sdlc feature artifacts
- `docs/` — project documentation

### Feature work (xq-sdlc)

For any feature, read **`intent/<feature-slug>/summary.md` first** for current state in this repo.

| Path | Purpose |
|------|---------|
| `intent/<feature-slug>/intent.md` | Single-repo intent only (not used for cross-repo) |
| `intent/<feature-slug>/spec.md` | Spec or sub-spec for this repo |
| `intent/<feature-slug>/plan.md` | Implementation plan after spec approval |
| `intent/<feature-slug>/summary.md` | Living summary (no approval field) |

Stage order: **intent → spec → plan → build**. Canonical rules: `docs/artifacts.md` in the xq-sdlc plugin repo.

**Approval:** You may set artifact `status` to `draft` or `in-review` only — **never** set `status: approved`. A human sets approval and fills `approved_by` / `approved_at`.

Cross-repo features use a parent issue in `ExperienceQuality/.github` (intent on the body; shared spec and whole-feature summary in marked comments). Sub-specs need the shared spec approved first.

### Verify your work

```bash
# Build
./scripts/build.sh

# Test
./scripts/run-package-tests.sh && ./scripts/run-unit-tests.sh

# Lint
swiftlint lint --config .swiftlint.yml --strict && ./scripts/check-architecture.sh && ./scripts/check-architecture.sh --fixtures
```

The unit test run is slow (a simulator run); expect several minutes.

### Maintaining this file

Anthropic's **claude-md-management** plugin can help keep `CLAUDE.md` accurate without growing it; prefer editing the repo map and commands above when they change.
