---
feature: device-only-ui-tests
stage: design
status: approved
approved_by: David
approved_at: 2 Jan 2026

---

# Intent: device-only-ui-tests

## Problem

UI tests can run on the wrong target. `scripts/run-device-ui-tests.sh` resolves its device through `scripts/plugged-iphone-udid.sh`, which falls back to the only plugged-in iPhone when the name filter matches nothing, so another phone can be used. `scripts/run-ui-tests.sh` and the CI `ui-tests` job run the UI suite on a Simulator. `AGENTS.md` (D9) and `.cursor/rules/xcuitest-device.mdc` make the Simulator the UI-test evidence channel, so the device run is treated as local-only.

## Who is affected

- Maintainers who run the verify phase locally on the dedicated test phone.
- CI, which currently runs a Simulator UI job that is not needed.

## Desired outcome

- UI tests run only on the physical device named `IphoneTest`. No other device and no Simulator is used.
- If `IphoneTest` is not connected, the UI-test run fails instead of falling back to another device.
- UI tests are not part of the sdlc verify stage and not part of CI. They run on demand with `scripts/run-device-ui-tests.sh`, against `IphoneTest` only.
- D9 is superseded: the Simulator is no longer the UI-test evidence channel. `AGENTS.md` is updated to match. `.cursor/rules/xcuitest-device.mdc` is removed on purpose, so no change is needed there.

## Constraints

- Device selection is by exact name `IphoneTest`, matched case-insensitively, against online devices only. No device-ID override that could point at another phone.
- Only the UI-test path changes. `archive-ipa.sh`, `verify-device-reinstall-persistence.sh`, `plugged-iphone-udid.sh` and unit tests keep their current behaviour.
- The CI unit-test job and its static checks stay as they are.

## Open questions

- Decided: `scripts/run-ui-tests.sh` is updated, not deleted. It becomes a thin wrapper that runs `scripts/run-device-ui-tests.sh`. Existing doc references stay valid and there is one device path.
- Decided: `.xq-sdlc/config.yml` `test:` is unchanged. UI tests are not part of the sdlc verify stage.
- Decided: the ten deleted `.cursor/` files are intentional. Only `AGENTS.md` needs the D9 update.
