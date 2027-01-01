# CLAUDE.md

Repo rules for all agents live in `AGENTS.md`; follow them too.

## XQ brand

This repo uses the Experience Quality brand kit in `xq-brand/`. Read `xq-brand/BRAND.md` before any UI, icon, colour, logo or copy-styling work.

- Take colours, type, radii and spacing from `xq-brand/tokens/tokens.json` (or the platform file generated from it). Don't add new hex values in product code; if a new colour is needed, add it to the tokens first.
- In product code use semantic tokens (accent, positive, negative, background, surface, text-primary, ...), not raw brand colours.
- Use logo and icon files from `xq-brand/logo/` and `xq-brand/app-icon/` as they are. Don't redraw, recolour or restyle the mark.
- Keep text contrast at WCAG AA or better in light and dark mode.
- In this app, views use `XQPalette` / `XQBrand` from `App/Theme/XQPalette.swift`, which mirrors `xq-brand/platforms/ios/XQBrand.swift`. Don't use system accent colours like `.blue` or `.green` for brand or gain/loss colours.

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
