---
feature: asset-update-units
stage: design
status: approved
approved_by: David
approved_at: 1 jan 2027
---

# Intent: asset-update-units

## Problem

Each asset has "Add Units" and "Subtract Units" actions (`App/AssetModel/AssetModelViews.swift`, backed by `FinanceStore.addUnits` and `subtractUnits`). To change a holding, the user must enter a delta. There is no way to set an asset's unit count to an exact value directly.

## Who is affected

Users of the finance app who track asset holdings and need to correct or reset an asset's unit count.

## Desired outcome

- "Add Units" and "Subtract Units" are removed from the asset UI entirely, and the `addUnits` and `subtractUnits` store operations in `FinanceCore` are removed with their tests.
- Transaction history is removed. The user no longer sees it, and each asset keeps only its current unit count.
- A new "Update Units" action sets the asset's absolute unit count to the value the user enters. It is not an add/subtract delta. It is the only way to change a unit count.
- The new count may be 0 or a decimal. Negative, empty and non-numeric input is rejected and the count stays unchanged.

## Constraints

- Brand and UI rules from `CLAUDE.md` and `xq-brand/` apply (semantic tokens, no system accent colours).
- Accessibility identifier `xq.asset.subtract-units`, and its add counterpart, (`App/AssetModel/FinanceAccessibility.swift`) go away with the feature. Any new identifier follows the same naming convention.
- Existing users keep their current unit counts. `totalUnits` is computed from the transaction list today (`FinanceCore/Sources/FinanceCore/Models.swift`), so removing history needs a data migration that carries each asset's total over. Old history is discarded and cannot be recovered afterwards.

## Open questions

None.
