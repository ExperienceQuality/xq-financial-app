# device-only-ui-tests: current state

## Decisions in force

- UI tests run only on the physical device `IphoneTest`; no Simulator, no fallback to other devices.
- Supersedes D9 (Simulator as UI-test evidence channel); `AGENTS.md` to be updated to match. `.cursor/rules/xcuitest-device.mdc` removed on purpose.
- CI `ui-tests` job to be removed. UI tests are not part of the sdlc verify stage; they run on demand with `scripts/run-device-ui-tests.sh`.
- `scripts/run-ui-tests.sh` becomes a thin wrapper for `scripts/run-device-ui-tests.sh`.

## Done

- Intent approved by David (`approved_by`, `approved_at` set): `intent/device-only-ui-tests/intent.md`.
- Spec approved by David: `intent/device-only-ui-tests/spec.md`.
- Plan approved by David: `intent/device-only-ui-tests/plan.md`, 7 steps.
- Build done, plan steps 1–6 implemented: device resolver (exact `IphoneTest`), `run-ui-tests.sh` wrapper, CI `ui-tests` job removed, D9 in `AGENTS.md`, `README.md`, `BUILD_AND_TEST.md` updated.
- Resolver checked against live `xctrace` output: matches `IphoneTest` (`00008101-000E548E34F0001E`); offline device name returns nothing.
- Plan step 7 (acceptance checks) partly done: scripts, workflow YAML and protected-file diff checked. Full verify gate still to run.
- Verify from the previous change passed on `asset-update-units` code: build, lint and tests (57 unit tests).

## Open

- Intent approval by a person (`approved_by` / `approved_at`).
- Open questions in `intent.md`: resolved (see Decisions in force).

## Next

- Verify passed, 1 round, on the current tree: build pass (24s), lint pass (about 5s), test pass (2m21s; 57 app unit tests, package suites pass). Recorded with `record_verify.py`.
- Next: fix verify blockers: none. Device UI run on `IphoneTest` still needs David's go-ahead.
- Device UI run on `IphoneTest`, after David freed app slots: suite ran, 39 tests, 38 passed, 1 failed: `CharacterizationUITests.testFitnessImportFixtureCreatesRoutineAndMalformedShowsError()` (`XCTAssertTrue failed - Element did not appear`). Result bundle: `build/ui-test-results/finance-ui-tests-device-20270102-154622.xcresult`. Not caused by the script changes; the test writes its fixture into the test runner's temp dir and passes the path to the app, which may not be readable on a physical device (not verified). Needs David's call: fix the test or accept the failure.
- Base changed to `origin/main` (`b1125b9`, Fitness feature removed). Local `main` fast-forwarded from `4485668`. Device-only changes re-applied; `.cursor/` deletions kept. Verify re-run on this base: build pass, lint pass, package + unit tests pass (21 unit tests). Recorded with `record_verify.py`.
- Fitness fixture fix (R11–R12, plan step 8) is moot on `origin/main`: the Fitness code it changed is removed upstream. Its edits were dropped from the working tree; the patch is backed up in the scratchpad (`device-only-backup/tracked.patch`). Spec and plan still say R11/step 8 apply; they need updating before they are used again.
- Earlier, on the pre-Fitness-removal base (approved "Fix in app"): spec R11–R12 and plan step 8 approved by David. Implemented:
  - `App/FitnessViews.swift`: `FitnessImportTestHook` reads fixture JSON from `XQ_FITNESS_IMPORT_FIXTURE_JSON` under `--xq-ui-testing`, writes it to the app temp dir, returns that URL. Path-argument form unchanged.
  - `App/Fitness/FitnessCoordinatorView.swift`: passes `ProcessInfo.processInfo.environment` to the hook.
  - `AppUITests/CharacterizationUITests.swift`: `testFitnessImportFixtureCreatesRoutineAndMalformedShowsError` passes JSON through the env var. `writeTemporaryFixture` removed. This is an explicit spec exception (R11), not a weakening.
  - `AppTests/CharacterizationContractTests.swift`: new `testFixtureJSONEnvironmentWritesReadableFileOnlyUnderUITesting`.
  - Build pass, lint pass, unit tests 58/58 pass (was 57).
  - Device UI suite re-run (17:26) FAILED at install again: `This device has reached the maximum number of installed apps using a free developer profile`. No tests ran. Needs David to free app slots on `IphoneTest` (or move to a paid team), then re-run.
- Verify re-run on the fixed tree: build pass, lint pass, package + unit tests pass (58/58). Recorded with `record_verify.py`.
- Open: device UI run of the fixture test and the full suite still pending (blocked by app slots).
- Earlier device attempt FAILED before any test ran: the device's free developer profile is at its app limit, so Xcode cannot install `ios-xq-finance-app` (`This device has reached the maximum number of installed apps using a free developer profile`). Resolver picked `IphoneTest` (`00008101-000E548E34F0001E`) correctly. Blocker is device app slots, not script code. Needs David: free up app slots on `IphoneTest`, or use a paid team profile, then re-run.
- Cleared stale Xcode DerivedData for this project (`ios-xq-finance-app-dmuucdzqjtmfpqarvldhfhoenbjl`) after a missing-provisioning-profile error; regenerable cache.
