# Changelog

## Unreleased

- Removed the Fitness feature from the app: the `FitnessCore` package, the Fitness tab and its feature-flag path (`AppFeatureFlags`, `--xq-fitness-tab-enabled`), the Fitness coordinators, views and UI/unit tests. Finance is now the only tab. On-disk Fitness data is not deleted by this change, and the app no longer reads it.
- Applied the XQ Linked rings brand: new app icon, brand accent and gain/loss colours with light and dark mode, and the `xq-brand/` kit (logos, tokens, BRAND.md) with a CLAUDE.md note.

- Hide the Fitness tab in the default app shell while keeping Fitness code and on-disk data intact; UI tests can force the tab on with `--xq-fitness-tab-enabled` (with `--xq-ui-testing`).
- Added editable buy-lot units while preserving each lot's date and unit price.
- Fixed buy-lot transaction rows and headers to keep their controls inside the asset-card viewport on narrow iPhone layouts.
