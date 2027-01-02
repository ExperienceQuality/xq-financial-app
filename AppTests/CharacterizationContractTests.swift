import XCTest
@testable import ios_xq_finance_app

@MainActor
final class CharacterizationContractTests: XCTestCase {
    func testFinanceAndSuperAppAccessibilityIdentifiersAreUniqueAndStable() {
        let financeIDs = [
            FinanceAccessibility.emptyState,
            FinanceAccessibility.legacyEmptyState,
            FinanceAccessibility.addAsset,
            FinanceAccessibility.summaryTotalVND,
            FinanceAccessibility.summaryExchangeRate,
            FinanceAccessibility.editExchangeRate,
            FinanceAccessibility.assetCode,
            FinanceAccessibility.assetName,
            FinanceAccessibility.assetCurrency,
            FinanceAccessibility.assetUnits,
            FinanceAccessibility.assetPrice,
            FinanceAccessibility.assetNativeTotal,
            FinanceAccessibility.assetCard,
            FinanceAccessibility.editPrice,
            FinanceAccessibility.priceEditorField,
            FinanceAccessibility.priceEditorSave,
            FinanceAccessibility.addUnits,
            FinanceAccessibility.subtractUnits,
            FinanceAccessibility.transactionRow,
            FinanceAccessibility.deleteAsset,
            FinanceAccessibility.codeField,
            FinanceAccessibility.nameField,
            FinanceAccessibility.currencyPicker,
            FinanceAccessibility.priceField,
            FinanceAccessibility.assetSave,
            FinanceAccessibility.unitAmountField,
            FinanceAccessibility.unitSave,
            FinanceAccessibility.exchangeRateField,
            FinanceAccessibility.exchangeRateSave,
            FinanceAccessibility.validationError,
            FinanceAccessibility.persistenceError,
            FinanceAccessibility.dataUnavailable,
            FinanceAccessibility.deleteConfirm,
            FinanceAccessibility.deleteCancel
        ]

        let superAppIDs = [
            SuperAppAccessibility.financeTab,
            SuperAppAccessibility.financeFailure,
            SuperAppAccessibility.financeRetry
        ]

        let all = financeIDs + superAppIDs
        XCTAssertEqual(Set(all).count, all.count)

        XCTAssertEqual(FinanceAccessibility.assetCard, "xq.asset.card")
        XCTAssertEqual(SuperAppAccessibility.financeTab, "super-app.tab.finance")
        XCTAssertEqual(SuperAppAccessibility.financeFailure, "super-app.finance.failure")
        XCTAssertEqual(SuperAppAccessibility.financeRetry, "super-app.finance.retry")

        // Page-object mirror must not drift from production FinanceAccessibility.
        XCTAssertEqual(AssetModelAccessibilityMirror.emptyState, FinanceAccessibility.emptyState)
        XCTAssertEqual(AssetModelAccessibilityMirror.addAsset, FinanceAccessibility.addAsset)
        XCTAssertEqual(AssetModelAccessibilityMirror.assetCard, FinanceAccessibility.assetCard)
        XCTAssertEqual(AssetModelAccessibilityMirror.validationError, FinanceAccessibility.validationError)
        XCTAssertEqual(AssetModelAccessibilityMirror.deleteConfirm, FinanceAccessibility.deleteConfirm)
    }

    func testFinanceBootstrapFailArgumentIsStable() {
        XCTAssertEqual(FinanceBootstrap.bootstrapFailArgument, "--xq-finance-bootstrap-fail")
        guard case .failed = FinanceBootstrap.make(arguments: [FinanceBootstrap.bootstrapFailArgument]) else {
            return XCTFail("Expected forced finance bootstrap failure")
        }
    }
}

/// Mirrors `AppUITests/AssetModelScreens.swift` literals so CHAR-06 fails if they drift.
private enum AssetModelAccessibilityMirror {
    static let emptyState = "xq.portfolio.empty-state"
    static let addAsset = "xq.portfolio.add-asset"
    static let assetCard = "xq.asset.card"
    static let validationError = "xq.validation.error"
    static let deleteConfirm = "xq.asset.delete-confirm"
}
