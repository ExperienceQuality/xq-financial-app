---
feature: asset-update-units
stage: design
status: approved
approved_by: David 
approved_at: 1 Jan 2027
---

# Spec: asset-update-units

## Requirements

1. "Add Units" and "Subtract Units" are removed from the asset quick actions, asset details and unit editor.
2. Each asset offers "Update Units" in both the quick actions and asset details. It is enabled even when the count is 0.
3. "Update Units" sets the asset's unit count to the entered value. It does not add to or subtract from the current count.
4. Accepted input is a finite number that is 0 or greater, including decimals. Comma and dot both work as the decimal separator, as today.
5. Negative, empty and non-numeric input (including `nan` and `inf`) shows a validation error and changes nothing.
6. Transaction history is removed: no "Unit History" section, no latest-transaction row, and no history in newly saved data.
7. Existing data keeps every asset's current unit count after upgrade. This covers current snapshots (schema 3) in files and Keychain, and the legacy `portfolio.json` / legacy Keychain formats.
8. `addUnits`, `subtractUnits` and the types that exist only for them are removed from `FinanceCore`.

## Design

### Model (`FinanceCore/Sources/FinanceCore/Models.swift`)

- `FinancialAsset` stores `units: Double` (default 0). It replaces `transactions` and the computed `totalUnits`.
- `UnitTransaction` is removed from the public API.
- `FinancialSnapshot.currentSchemaVersion` goes from 3 to 4.

### Migration

- Decoding follows the stored `schemaVersion`:
  - 3 or lower: `units` is the sum of the asset's `transactions`. A sum below 0 (floating-point residue such as `0.3 - 0.1 - 0.2`) becomes 0.
  - 4: `units` is required. A missing field is a decode error, never a silent 0.
- A decoded older snapshot reports schema version 4.
- `ProductionFinancePersistence.load()` writes a migrated snapshot back at once, to primary, recovery and Keychain. If that write fails, load still returns the migrated data and the next save retries.
- File names (`financial-v3.json`, `financial-v3-recovery.json`) and the Keychain account name stay the same, so no second move of data is needed.
- `LegacyPortfolioMigrator` keeps its current validation and sums the legacy transactions into `units`.
- A version of the app older than this one cannot read schema 4. It reports "unsupported schema version" instead of overwriting the data. Downgrade is not supported.

### Store (`FinanceStore.swift`)

- New command `setUnits(assetID: UUID, units: Double)`.
- It throws `assetNotFound` for an unknown asset, and `unitsInvalid` unless the value is finite and 0 or greater. `-0` is stored as 0.
- The `unitsInvalid` message becomes "Units must be zero or greater."
- Remove `addUnits`, `subtractUnits`, `UnitOperation`, `duplicateTransactionID` and `insufficientUnits`.
- `updateAsset` (price edit) preserves `units`.

### App

- Routing: `FinanceCoordinating.showUnits(assetID:)` and the `units(UUID)` route lose the operation argument. `FinancePortfolioViewModel` gets `showUpdateUnits(assetID:)`.
- `UnitEditorViewModel` sends `setUnits`. The field is prefilled with the current count, like the price editor. Saving the untouched prefill leaves the stored count unchanged, even if it has more than 6 decimals.
- `UnitEditorView`: title "Update Units", field label "Units", with "Current: N units" below it.
- Empty-state text "then record units" becomes "then set its units".
- Identifiers: add `xq.asset.update-units`. Remove `xq.asset.add-units`, `xq.asset.subtract-units` and `xq.asset.unit-transaction`. Keep `xq.unit-editor.amount` and `xq.unit-editor.save`.
- `PersistenceSmokeTestRunner` seeds and verifies `units` in place of a transaction.
- Colours and styles come from `XQPalette` / `XQBrand`.

## Acceptance criteria

- [ ] AC1: No "Add Units" or "Subtract Units" control exists in quick actions or asset details.
- [ ] AC2: "Update Units" is in both places and is enabled for an asset with 0 units.
- [ ] AC3: With 10 units, entering 25 gives 25 and entering 3 gives 3. Card, details and portfolio total update.
- [ ] AC4: Entering 0 gives 0 and the asset stays in the list.
- [ ] AC5: Entering `0.00012` stores 0.00012. Entering `2,5` stores 2.5.
- [ ] AC6: `-3`, empty, `abc`, `nan` and `inf` each show a validation error and the count is unchanged.
- [ ] AC7: Cancel leaves the count unchanged.
- [ ] AC8: The new count survives an app relaunch.
- [ ] AC9: No unit history is visible anywhere.
- [ ] AC10: A schema 3 snapshot with `+10` and `-3` loads as 7 units, and the saved files contain no `transactions` key.
- [ ] AC11: Legacy portfolio data loads with each asset's summed units.
- [ ] AC12: Asset code, name, currency, price and exchange rate are unchanged by migration.
- [ ] AC13: Editing a price does not change the unit count.
- [ ] AC14: Build, package tests, unit tests, UI tests, lint and architecture checks pass.

## Test plan

Each behaviour is tested at the lowest level that can prove it.

### Package tests (`FinanceCoreTests`)

| Test | Covers |
|------|--------|
| `setUnits` replaces the count, both up and down | AC3 |
| `setUnits` accepts 0, `-0` and small decimals | AC4, AC5 |
| `setUnits` rejects negative, NaN, infinity and unknown asset, with no save | AC6 |
| Failed save leaves the in-memory count unchanged | R5 |
| `updateAsset` preserves units | AC13 |
| Schema 3 decode sums transactions, keeps other fields, clamps residue to 0 | AC10, AC12 |
| Schema 4 asset without `units` fails to decode | Migration design |
| Migrating load rewrites primary and recovery without `transactions` | AC10 |
| Migration from recovery file when primary is corrupt | R7 |
| Legacy migration sums units and handles an asset with no transactions | AC11 |

Remove or rewrite the add/subtract and transaction tests in `FinanceStoreTests`, `LegacyMigrationTests` and `ProductionFinancePersistenceTests`. Keychain-backed load cannot run in package tests (empty service name there), so R7 for Keychain is covered by the device check below.

### App unit tests (`AppTests`)

| Test | Covers |
|------|--------|
| Unit editor prefills the current count and saves a new one | AC3 |
| Unit editor shows an error and stays open for each invalid input | AC6 |
| Unit editor accepts a comma decimal | AC5 |
| Saving the untouched prefill keeps full precision | Editor design |
| Coordinator presents and dismisses the units sheet | R2 |
| Identifier contract lists `update-units` and not the removed ones | AC1 |

Update `FinanceViewModelTests`, `FinanceCoordinatorTests` and `CharacterizationContractTests`.

### UI tests (`AppUITests`)

| Test | Covers |
|------|--------|
| Update 0 to 5 to 3, checking card and portfolio total | AC3 |
| Update to 0 keeps the asset, and the button stays enabled | AC2, AC4 |
| Invalid input, then Cancel, keeps the old count | AC6, AC7 |
| Count persists after relaunch | AC8 |
| Add, subtract and history elements do not exist | AC1, AC9 |

Update `AssetModelE2ETests`, `AssetModelScreens` and `CharacterizationUITests`.

### Manual check

- On a device: install the current build, record units on two assets, upgrade to the new build, and confirm both counts and the total match (AC10, AC12, including Keychain).
- Run `scripts/verify-device-reinstall-persistence.sh` (R7).
- Check the new editor in light and dark mode.

### Commands

```bash
./scripts/build.sh
./scripts/run-package-tests.sh && ./scripts/run-unit-tests.sh
./scripts/run-ui-tests.sh
swiftlint lint --config .swiftlint.yml --strict && ./scripts/check-architecture.sh && ./scripts/check-architecture.sh --fixtures
```

The xq-sdlc `test` command does not include UI tests, so run them separately.

## Out of scope

- Recording, exporting or restoring unit history.
- Deleting the old `portfolio.json` file or legacy Keychain entry, which still hold legacy history after migration.
- Locale-aware number parsing (`1,000` is read as 1, as today).
- Unused buy-lot and deduction identifiers in `App/XQAccessibilityIdentifier.swift`.
- Fitness features.
