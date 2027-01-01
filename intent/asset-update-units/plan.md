---
feature: asset-update-units
stage: plan
status: approved
approved_by: David
approved_at:
---

# Plan: asset-update-units

## Context

Replace "Add Units" / "Subtract Units" with "Update Units" (sets an absolute count) and remove transaction history, with a schema 3 to 4 migration that keeps counts. Source: `intent/asset-update-units/spec.md` (approved by David, 1 Jan 2027). Goal of this plan: tasks that can be written in parallel.

## How parallel works

- Names and signatures are fixed below, so five lanes can be written at the same time.
- Each file belongs to exactly one lane. Same checkout, branch `feat/asset-update-units` (not `main`).
- Lanes do **not** build or run tests. The app does not compile until A, C and D are all in, and `xcodebuild` runs would collide on `build/DerivedData`. All verification is in the final step.

## Fixed contract

```swift
// FinanceCore
FinancialAsset(id:code:name:currency:price:units: Double = 0)   // var units
FinancialSnapshot.currentSchemaVersion == 4
FinanceCommand.setUnits(assetID: UUID, units: Double)
FinanceStoreError.unitsInvalid          // "Units must be zero or greater."
// removed: UnitTransaction, UnitOperation, addUnits, subtractUnits,
//          totalUnits, duplicateTransactionID, insufficientUnits

// App
FinanceCoordinating.showUnits(assetID: UUID)      // sheet case units(UUID)
FinancePortfolioViewModel.showUpdateUnits(assetID: UUID)
UnitEditorViewModel(store:assetID:coordinator:)   // amount, errorMessage, currentUnits: Double?, save()
FinanceAccessibility.updateUnits = "xq.asset.update-units"
// kept: xq.unit-editor.amount, xq.unit-editor.save, xq.asset.units
// removed: addUnits, subtractUnits, transactionRow
```

Removing these accessibility IDs is flagged by the spec, as `AGENTS.md` requires for frozen IDs.

## Step 0 (first, tiny)

- [ ] Create branch `feat/asset-update-units`.

## Wave 1: parallel

### [ ] A. Core model, store, migration
Files in `FinanceCore/Sources/FinanceCore/`: `Models.swift`, `FinanceStore.swift`, `FinancePersistence.swift`
- `units` replaces `transactions`. Custom decoding by `schemaVersion`: 3 or lower sums `transactions` (private legacy type) and clamps below 0 to 0; 4 requires `units`. Decoded version becomes 4.
- `setUnits`: finite and 0 or greater, `-0` stored as 0. `updateAsset` keeps `units`.
- `ProductionFinancePersistence.load()` writes a migrated snapshot back with `try?`, reusing `save(_:)`.
- `LegacyPortfolioMigrator` keeps its validation and sums into `units`.

### [ ] B. Package tests
Files in `FinanceCore/Tests/FinanceCoreTests/`: `FinanceStoreTests.swift`, `LegacyMigrationTests.swift`, `ProductionFinancePersistenceTests.swift`
- Cases from the spec's package test table (AC3-6, AC10-13).
- Migration tests use hand-written schema 3 JSON, not model initialisers.

### [ ] C. App logic and its unit tests
Files: `App/Finance/FinanceEditorViewModels.swift`, `FinancePortfolioViewModel.swift`, `FinanceCoordinating.swift`, `FinanceCoordinatorView.swift`, `App/Coordination/FinanceTabCoordinator.swift`, `AppTests/FinanceViewModelTests.swift`, `AppTests/FinanceCoordinatorTests.swift`
- Prefill `amount` with `units.plainNumber`. If unchanged on save, dismiss without sending, so precision is kept.
- Reuse `String.decimalInput`. The store rejects `nan` and `inf`.

### [ ] D. Views, identifiers, smoke runner
Files: `App/AssetModel/AssetModelViews.swift`, `App/AssetModel/FinanceAccessibility.swift`, `App/Services/PersistenceSmokeTestRunner.swift`, `AppTests/CharacterizationContractTests.swift`
- One "Update Units" button in quick actions and details, `borderedProminent`, never disabled.
- Remove the history section and latest-transaction row.
- Editor title "Update Units", "Current: N units". Empty state "then set its units".
- Smoke runner seeds and verifies `units`.
- `XQPalette` / `XQBrand` only.

### [ ] E. UI tests
Files in `AppUITests/`: `AssetModelScreens.swift`, `AssetModelE2ETests.swift`, `CharacterizationUITests.swift`
- `openUpdateUnits()` replaces `openUnits(operation:)`. The field is prefilled, so clear it before typing, the same way as the price editor.
- Cases from the spec's UI test table (AC1-4, AC6-9).

## Wave 2: integrate and verify (one at a time)

- [ ] F. Fix compile breaks, then run in order:

```bash
swift test --package-path FinanceCore
./scripts/build.sh
./scripts/run-package-tests.sh && ./scripts/run-unit-tests.sh
./scripts/run-ui-tests.sh
swiftlint lint --config .swiftlint.yml --strict && ./scripts/check-architecture.sh && ./scripts/check-architecture.sh --fixtures
```

- [ ] G. Check the editor in the simulator, light and dark mode. Grep for `totalUnits|UnitTransaction|UnitOperation` returns only the private legacy decoding.
- [ ] H. Manual, by you, on a device: upgrade from the old build and confirm counts and total match; run `scripts/verify-device-reinstall-persistence.sh`.

## Out of scope

As in the spec: no history export, no deletion of legacy `portfolio.json` / Keychain entry, no locale-aware parsing.
