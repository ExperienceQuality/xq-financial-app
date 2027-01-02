---
feature: device-only-ui-tests
stage: design
status: approved
approved_by: David  
approved_at: 2 Jan 2026
---

# Spec: device-only-ui-tests

Source: [intent.md](intent.md) (approved by David, 2 Jan 2026).

## Requirements

1. `scripts/run-device-ui-tests.sh` runs UI tests only on the physical device named `IphoneTest`.
2. Device match is an exact name match, case-insensitive, against online devices only. It must not fall back to a model match, to the only plugged-in iPhone, or to any other device.
3. The script has no `IOS_DEVICE_ID` or `IOS_DEVICE_NAME` override for UI tests.
4. If `IphoneTest` is not connected, the script prints an error naming `IphoneTest`, exits 1, and does not call `xcodebuild`.
5. `scripts/run-ui-tests.sh` no longer uses a Simulator destination. It delegates to `scripts/run-device-ui-tests.sh`.
6. `.github/workflows/test.yml` has no `ui-tests` job. The unit-test job is unchanged.
7. `AGENTS.md` D9 text says UI tests are device-only. The Simulator is no longer the UI-test evidence channel.
8. `README.md` and the "UI (Simulator)" section of `BUILD_AND_TEST.md` no longer describe a Simulator UI run.
9. `.xq-sdlc/config.yml` is unchanged. UI tests are not part of the sdlc verify stage.
10. `scripts/archive-ipa.sh`, `scripts/verify-device-reinstall-persistence.sh`, `scripts/plugged-iphone-udid.sh`, and the unit-test scripts are unchanged.
11. (Amendment, draft 2 Jan 2026.) The fitness import fixture UI test `testFitnessImportFixtureCreatesRoutineAndMalformedShowsError` fails on the physical device because it passes a test-runner temp file path that the app cannot read. Fix in the app: when `--xq-ui-testing` is set, `FitnessImportTestHook` reads fixture JSON from the launch environment variable `XQ_FITNESS_IMPORT_FIXTURE_JSON`, writes it to the app's own temporary directory, and returns that file URL to the existing import path.
12. (Amendment.) The existing path-argument form `--xq-fitness-import-fixture <path>` and its `AppTests` checks are unchanged.

## Design

**`scripts/run-device-ui-tests.sh`** resolves the UDID inline, not through `plugged-iphone-udid.sh`. That script's fallback behaviour is the reason other phones can be picked.

- Source: `xcrun xctrace list devices`, section `== Devices ==` only (online devices, not `== Devices Offline ==`).
- Match: the device name, with the trailing `(<version>) (<UDID>)` removed, compared to `IphoneTest` case-insensitively. Exact equality, not substring.
- Output: the UDID of the first match. If there is none, the script exits 1 with the error from requirement 4.
- Then the existing flow runs unchanged: `generate-project.sh`, then `xcodebuild` with `-destination "platform=iOS,id=${DEVICE_ID}"`, `DEVELOPMENT_TEAM`, `-allowProvisioningUpdates`, and `-resultBundlePath` under `build/ui-test-results/`.

**`scripts/run-ui-tests.sh`** becomes:

```bash
#!/usr/bin/env bash
# UI tests run only on the physical device IphoneTest. See run-device-ui-tests.sh.
set -euo pipefail
exec "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/run-device-ui-tests.sh" "$@"
```

**CI:** delete the `ui-tests` job from `.github/workflows/test.yml`. No replacement job.

**Docs:** `AGENTS.md` line 17–18 (D9 bullet), `README.md` around line 22, and `BUILD_AND_TEST.md` "UI (Simulator)" section. Replace the Simulator instructions with the device command. `.cursor/rules/xcuitest-device.mdc` is deleted on purpose and is not restored.

**Unchanged:** `resolve-simulator-destination.sh` stays, because `run-unit-tests.sh` still uses it.

## Acceptance criteria

- [ ] With `IphoneTest` connected, `./scripts/run-device-ui-tests.sh` prints `Using dedicated physical device: IphoneTest (<UDID>)` and runs the UI suite on that UDID.
- [ ] With `IphoneTest` disconnected and another iPhone connected, the script exits 1 with the `IphoneTest is not connected` error and no `xcodebuild` call runs.
- [ ] `grep -ni "simulator" scripts/run-ui-tests.sh scripts/run-device-ui-tests.sh` returns no matches.
- [ ] `./scripts/run-ui-tests.sh` runs `run-device-ui-tests.sh` with the same arguments.
- [ ] `grep -n "ui-tests" .github/workflows/test.yml` returns no matches.
- [ ] `AGENTS.md` D9 text, `README.md`, and `BUILD_AND_TEST.md` describe device-only UI tests with no Simulator UI instructions.
- [ ] `git diff -- .xq-sdlc/config.yml scripts/archive-ipa.sh scripts/verify-device-reinstall-persistence.sh scripts/plugged-iphone-udid.sh scripts/run-unit-tests.sh` is empty.
- [ ] Verify config passes: `./scripts/build.sh`, the lint command, and `./scripts/run-package-tests.sh && ./scripts/run-unit-tests.sh`.
- [ ] (R11–R12) The new env-based fixture path has an `AppTests` check, and the existing path-argument checks still pass.
- [ ] (R11) `testFitnessImportFixtureCreatesRoutineAndMalformedShowsError` passes on `IphoneTest`.

## Out of scope

- Changing the UI test suite itself (`AppUITests/`) or its accessibility identifiers. Exception (R11): the one fixture test and its helpers in `CharacterizationUITests.swift`.
- App changes other than `FitnessImportTestHook` in `App/FitnessViews.swift` and its single call site in `App/Fitness/FitnessCoordinatorView.swift` (R11).
- Removing `plugged-iphone-udid.sh` or changing its fallback behaviour. Other scripts depend on it.
- Restoring the deleted `.cursor/` files.
- Running the device UI suite as part of verify or CI.
- Any change to `xq-sdlc` config beyond what is listed above.
