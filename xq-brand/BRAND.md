# Experience Quality (XQ) brand kit

Version 1.0.0. The Linked rings mark: two interlocked rings (people and product) with a spark where they meet. Use this kit for every XQ product, site, repo and document.

## Files

| Need | File |
| --- | --- |
| Logo mark, light background | `logo/svg/xq-mark.svg` |
| Logo mark, dark background | `logo/svg/xq-mark-on-dark.svg` |
| Mark below 32 px (heavier rings) | `logo/svg/xq-mark-small.svg` |
| One colour (print, stamps, watermarks) | `logo/svg/xq-mark-mono-ink.svg`, `logo/svg/xq-mark-mono-white.svg` |
| Horizontal lockup | `logo/svg/xq-lockup-horizontal.svg` (plus `-on-dark`, `-mono-ink`, `-mono-white`) |
| Stacked lockup | `logo/svg/xq-lockup-stacked.svg` |
| PNG mark | `logo/png/xq-mark-on-white-*.png`, `logo/png/xq-mark-on-ink-*.png` |
| App icon | `app-icon/xq-app-icon.svg`, `app-icon/xq-app-icon-1024.png` and smaller PNGs |
| Design tokens (source of truth) | `tokens/tokens.json` |
| Web | `platforms/web/xq-tokens.css` |
| iOS / SwiftUI | `platforms/ios/XQBrand.swift` |

The mark SVGs use a mask for the over-and-under cut, so they work on any background. The lockup SVGs set the wordmark as live text in Space Grotesk; where the font is missing they fall back to the system font, so convert text to outlines before sending lockups to print.

## Logo rules

- Keep clear space on every side equal to the spark's height (about 20% of the mark's height).
- Smallest sizes: mark 20 px, horizontal lockup 96 px wide. Below 32 px use `xq-mark-small.svg`.
- Ring A (left) is indigo, ring B (right) is teal, the spark is amber. On dark backgrounds ring A is white and ring B is bright teal.
- The right ring passes over the left ring at the top and under it at the bottom. Never flip, rotate, recolour one ring alone, add effects, or stretch the mark.
- The wordmark is "Experience" in Space Grotesk Regular and "Quality" in Space Grotesk Bold, on one line or stacked.
- The app icon is the on-dark mark on an indigo square. Supply it full bleed; iOS and Android add their own corner mask.

## Colour

| Name | Hex | Use |
| --- | --- | --- |
| Indigo | `#2B2D8C` | Primary, accent, buttons, links |
| Indigo deep | `#1A1B5E` | Pressed and hover |
| Teal | `#0E8C7E` | Fills, charts, large text |
| Teal bright | `#3FD1BE` | Teal on dark backgrounds |
| Amber | `#F2A33A` | The spark, highlights. Never small text on white |
| Ink | `#1A1B2E` | Text on light; dark-mode background |
| Slate | `#4A4C6A` | Secondary text |
| Mist | `#B8BAD6` | Secondary text on dark |
| Line | `#E3E4EE` | Dividers, borders |
| Canvas | `#F6F6FA` | Page background |
| Red | `#E5484D` | Negative and destructive base |
| Violet | `#7C5CFF` | Fourth chart colour, rare accents |

In product code use the semantic tokens (`background`, `surface`, `text-primary`, `text-secondary`, `divider`, `accent`, `positive`, `negative`, `highlight`, `chart-1` to `chart-4`). They switch between light and dark mode for you.

A few semantic values are marked derived in `tokens.json`. They exist because brand teal (4.1:1) and brand red (3.9:1) are too light for small text on white, and indigo is too dark to read on ink. Keep text at WCAG AA (4.5:1) or better.

### Finance-specific

- Gains and positive amounts use `positive` (teal family), losses use `negative` (red family). Always pair the colour with a sign or an arrow, never colour alone.
- Show money in tabular (monospaced) digits so columns line up.
- Charts use `chart-1` to `chart-4` in that order.

## Type

- Display: Space Grotesk (wordmark, headings, hero numbers on the web and in marketing).
- Text: Inter on the web. Native iOS and Android apps use the system font for UI text so Dynamic Type and accessibility work.
- Eyebrow labels: 13 px, semibold, uppercase, 0.08 em tracking, `text-secondary`.

## Shape

- Corner radius: 12 (small), 14 (medium), 20 (cards).
- Spacing scale: 4, 8, 12, 16, 24, 32.
