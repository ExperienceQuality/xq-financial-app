---
feature: device-only-ui-tests
stage: plan
status: approved
approved_by: David
approved_at: 2 Jan 2026
---

# Plan: device-only-ui-tests

Source: [spec.md](spec.md) (approved by David, 2 Jan 2026).

## Ordered steps

1. [ ] Make `scripts/run-device-ui-tests.sh` resolve only an exact, case-insensitive `IphoneTest` match from `== Devices ==` in `xcrun xctrace list devices`. Exit 1 with the "not connected" error if missing. Remove the `IOS_DEVICE_NAME` / `IOS_DEVICE_ID` overrides. (spec R1–R4)
2. [ ] Replace the body of `scripts/run-ui-tests.sh` with the `exec` wrapper to `run-device-ui-tests.sh`. Remove the Simulator destination logic. (spec R5)
3. [ ] Delete the `ui-tests` job from `.github/workflows/test.yml`. Leave the `unit-tests` job unchanged. (spec R6)
4. [ ] Update the D9 bullet in `AGENTS.md` (lines 17–18) to say UI tests are device-only on `IphoneTest` and the Simulator is no longer the evidence channel. (spec R7)
5. [ ] Update `README.md` "UI tests" section (lines 19–33): device command only, no Simulator command, no `IOS_DEVICE_*` override line. (spec R8)
6. [ ] Update `BUILD_AND_TEST.md` "UI (Simulator)" section (lines 52–62) to "UI (device)" pointing to `run-device-ui-tests.sh`. Keep the launch-argument notes (`--xq-ui-testing`, `--xq-ui-testing-reset`, `--xq-fitness-tab-enabled`, XCResult location) under the device section. Remove `IOS_SIMULATOR_NAME` / `IOS_SIMULATOR_OS`. In the "Physical device" section, drop `IOS_DEVICE_NAME` / `IOS_DEVICE_ID` from the `run-device-ui-tests.sh` line only; keep them for archive. (spec R8)
7. [ ] Run the spec acceptance checks and the verify config (build, lint, package and unit tests). Confirm `git diff` is empty for the protected files. (spec R9, R10; acceptance list)
8. [ ] Fix the fixture UI test on device: `App/FitnessViews.swift` reads `XQ_FITNESS_IMPORT_FIXTURE_JSON` under `--xq-ui-testing`, writes it to the app's temp dir, and returns that URL. Wire `App/Fitness/FitnessCoordinatorView.swift` to pass the process environment. Change `AppUITests/CharacterizationUITests.swift` test `testFitnessImportFixtureCreatesRoutineAndMalformedShowsError` to pass JSON through the env var. Add an `AppTests` check for the env path. Re-run the device UI suite. (spec R11–R12)

## Files to change

| Step | File | Change |
|------|------|--------|
| 1 | `scripts/run-device-ui-tests.sh` | Inline UDID resolver, exact name match, no fallback or overrides |
| 2 | `scripts/run-ui-tests.sh` | `exec` wrapper to device script |
| 3 | `.github/workflows/test.yml` | Remove `ui-tests` job (lines 65–99) |
| 4 | `AGENTS.md` | D9 bullet (lines 17–18) |
| 5 | `README.md` | UI tests section (lines 19–33) |
| 6 | `BUILD_AND_TEST.md` | UI section (lines 52–62); physical device line (67) and note (72) |
| 8 | `App/FitnessViews.swift`, `App/Fitness/FitnessCoordinatorView.swift` | Env-based fixture input in `FitnessImportTestHook`; one call-site change |
| 8 | `AppUITests/CharacterizationUITests.swift`, `AppTests/CharacterizationContractTests.swift` | Fixture test passes JSON via env; new env-path unit check |

Not touched: `.xq-sdlc/config.yml`, `scripts/archive-ipa.sh`, `scripts/verify-device-reinstall-persistence.sh`, `scripts/plugged-iphone-udid.sh`, `scripts/run-unit-tests.sh`, `scripts/resolve-simulator-destination.sh`, `.cursor/`, `AppUITests/`.

## Verification

1. Script resolves only `IphoneTest`:
   - `bash -n scripts/run-device-ui-tests.sh` passes.
   - With `IphoneTest` connected: the script prints `Using dedicated physical device: IphoneTest (<UDID>)`. Run it once on the phone as a manual check (this installs and runs the UI suite on the phone, so confirm first).
   - Without `IphoneTest`: `./scripts/run-device-ui-tests.sh; echo $?` prints the "not connected" error and exits 1. No `xcodebuild` call. Check with `bash -x` or by reading the output.
2. `bash -n scripts/run-ui-tests.sh` passes. `grep -n "exec" scripts/run-ui-tests.sh` shows the `exec` to `run-device-ui-tests.sh`.
3. `grep -ni "simulator" scripts/run-ui-tests.sh scripts/run-device-ui-tests.sh` returns no matches.
4. `grep -n "ui-tests" .github/workflows/test.yml` returns no matches. Also check YAML parses: `python3 -c "import yaml,sys; yaml.safe_load(open('.github/workflows/test.yml'))"`.
5. `grep -n "D9" AGENTS.md` shows the device-only wording. README and BUILD_AND_TEST contain no "Simulator" UI run instructions (`grep -ni "simulator" README.md BUILD_AND_TEST.md` shows only the archive/unit-test mentions, if any).
6. `git diff --stat -- .xq-sdlc/config.yml scripts/archive-ipa.sh scripts/verify-device-reinstall-persistence.sh scripts/plugged-iphone-udid.sh scripts/run-unit-tests.sh` is empty.
7. Verify config: `./scripts/build.sh`, the lint command from `.xq-sdlc/config.yml`, and `./scripts/run-package-tests.sh && ./scripts/run-unit-tests.sh`. All must pass.
