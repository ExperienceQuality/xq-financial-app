# CLAUDE.md

Repo rules for all agents live in `AGENTS.md`; follow them too.

## XQ brand

This repo uses the Experience Quality brand kit in `xq-brand/`. Read `xq-brand/BRAND.md` before any UI, icon, colour, logo or copy-styling work.

- Take colours, type, radii and spacing from `xq-brand/tokens/tokens.json` (or the platform file generated from it). Don't add new hex values in product code; if a new colour is needed, add it to the tokens first.
- In product code use semantic tokens (accent, positive, negative, background, surface, text-primary, ...), not raw brand colours.
- Use logo and icon files from `xq-brand/logo/` and `xq-brand/app-icon/` as they are. Don't redraw, recolour or restyle the mark.
- Keep text contrast at WCAG AA or better in light and dark mode.
- In this app, views use `XQPalette` / `XQBrand` from `App/Theme/XQPalette.swift`, which mirrors `xq-brand/platforms/ios/XQBrand.swift`. Don't use system accent colours like `.blue` or `.green` for brand or gain/loss colours.
