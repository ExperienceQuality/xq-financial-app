import XCTest

@MainActor
final class AssetModelE2ETests: FinanceUITestCase {
    func testEmptyPortfolioShowsVNDHeaderAndAddAssetAction() {
        let portfolio = AssetModelPortfolioScreen(application: financeApp)

        portfolio.emptyState.requireExistence()
        XCTAssertEqual(portfolio.summaryTotalVND.requireExistence().label, "₫0")
        portfolio.summaryExchangeRate.requireExistence()
        portfolio.addAssetButton.requireExistence()
    }

    func testCreateUSDAndVNDAssetsStartsAtZeroAndCardsUseNativeCurrency() {
        var portfolio = AssetModelPortfolioScreen(application: financeApp)
        portfolio.openAddAsset().create(code: "USD1", name: "Dollar Asset", currency: "USD")
        portfolio.openAddAsset().create(code: "VND1", name: "Dong Asset", currency: "VND")

        portfolio.assetCard(code: "USD1").requireExistence()
        portfolio.assetCard(code: "VND1").requireExistence()
        _ = portfolio.openAsset(code: "USD1")
        XCTAssertTrue(portfolio.assetCard(code: "USD1").requireExistence().label.contains("$0"))
        portfolio = AssetModelPortfolioScreen(application: financeApp)
        _ = portfolio.openAsset(code: "VND1")
        XCTAssertTrue(portfolio.assetCard(code: "VND1").requireExistence().label.contains("₫0"))
    }

    func testPriceEditUpdatesNativeCardAndPortfolioSummary() {
        var portfolio = AssetModelPortfolioScreen(application: financeApp)
        portfolio.openAddAsset().create(code: "PRICE", name: "Priced Asset", currency: "VND")
        let detail = portfolio.openAsset(code: "PRICE")
        detail.openPriceEditor().save(price: "100000")

        XCTAssertTrue(detail.revealPrice().requireExistence().label.contains("100000"))
        let summary = AssetModelPortfolioScreen(application: financeApp).revealSummary().summaryTotalVND
        XCTAssertEqual(summary.requireExistence().label, "₫0")
    }

    func testExchangeRateChangeRecalculatesUSDContributionButNotVNDAsset() {
        var portfolio = AssetModelPortfolioScreen(application: financeApp)
        portfolio.openAddAsset().create(code: "USD", name: "Dollar Asset", currency: "USD", price: "100")
        portfolio.assetCard(code: "USD").requireExistence()
        portfolio.openAsset(code: "USD").openUpdateUnits()
            .saveExpectingDismissal(amount: "2")
        portfolio = AssetModelPortfolioScreen(application: financeApp)
        portfolio.openAddAsset().create(code: "VND", name: "Dong Asset", currency: "VND", price: "100000")
        portfolio.assetCard(code: "VND").requireExistence()
        portfolio.openAsset(code: "VND").openUpdateUnits()
            .saveExpectingDismissal(amount: "3")

        portfolio = AssetModelPortfolioScreen(application: financeApp)
        portfolio.revealSummary()
        portfolio.openExchangeRate().saveExpectingDismissal(rate: "25000")
        portfolio.revealSummary()
        portfolio.summaryTotalVND.requireLabel("₫5,300,000")
        portfolio.revealAsset(code: "USD")
        portfolio.revealAsset(code: "VND")
        XCTAssertTrue(portfolio.assetCard(code: "VND").requireExistence().label.contains("₫300,000"))
        XCTAssertTrue(portfolio.assetCard(code: "USD").requireExistence().label.contains("$200"))
        portfolio.openExchangeRate().saveExpectingDismissal(rate: "26000")
        portfolio.revealSummary()
        portfolio.summaryTotalVND.requireLabel("₫5,500,000")
        portfolio.revealAsset(code: "USD")
        portfolio.revealAsset(code: "VND")
        XCTAssertTrue(portfolio.assetCard(code: "VND").requireExistence().label.contains("₫300,000"))
        XCTAssertTrue(portfolio.assetCard(code: "USD").requireExistence().label.contains("$200"))
    }

    func testUpdateUnitsSetsAbsoluteCountAndRecalculatesSummary() {
        var portfolio = AssetModelPortfolioScreen(application: financeApp)
        portfolio.openAddAsset().create(code: "UNIT", name: "Unit Asset", currency: "VND", price: "100")
        var detail = portfolio.openAsset(code: "UNIT")
        detail.openUpdateUnits().saveExpectingDismissal(amount: "5")
        XCTAssertTrue(AssetModelPortfolioScreen(application: financeApp)
            .assetCard(code: "UNIT").requireExistence().label.contains("5"))
        XCTAssertEqual(AssetModelPortfolioScreen(application: financeApp).summaryTotalVND.requireExistence().label, "₫500")

        detail = AssetModelPortfolioScreen(application: financeApp).openAsset(code: "UNIT")
        detail.openUpdateUnits().saveExpectingDismissal(amount: "3")
        XCTAssertTrue(AssetModelPortfolioScreen(application: financeApp)
            .assetCard(code: "UNIT").requireExistence().label.contains("3"))
        XCTAssertEqual(AssetModelPortfolioScreen(application: financeApp).summaryTotalVND.requireExistence().label, "₫300")
    }

    func testUpdateUnitsToZeroKeepsAssetAndButtonStaysEnabled() {
        let portfolio = AssetModelPortfolioScreen(application: financeApp)
        portfolio.openAddAsset().create(code: "ZERO", name: "Zero Asset", currency: "VND", price: "100")
        let detail = portfolio.openAsset(code: "ZERO")
        XCTAssertTrue(detail.updateUnitsButton.requireExistence().isEnabled)

        detail.openUpdateUnits().saveExpectingDismissal(amount: "4")
        detail.openUpdateUnits().saveExpectingDismissal(amount: "0")

        let refreshed = AssetModelPortfolioScreen(application: financeApp)
        XCTAssertTrue(refreshed.assetCard(code: "ZERO").requireExistence().exists)
        XCTAssertEqual(refreshed.summaryTotalVND.requireExistence().label, "₫0")
        XCTAssertTrue(detail.updateUnitsButton.requireExistence().isEnabled)
    }

    func testInvalidUnitInputShowsValidationAndCancelKeepsOldCount() {
        let portfolio = AssetModelPortfolioScreen(application: financeApp)
        portfolio.openAddAsset().create(code: "INVALID", name: "Invalid Asset", currency: "VND", price: "100")
        let detail = portfolio.openAsset(code: "INVALID")
        detail.openUpdateUnits().saveExpectingDismissal(amount: "7")

        for invalid in ["-3", "", "abc", "nan", "inf"] {
            let editor = detail.openUpdateUnits()
            editor.save(amount: invalid)
            financeApp.descendants(matching: .any)[AssetModelAccessibility.validationError]
                .requireExistence()
            editor.cancel()
            XCTAssertTrue(
                AssetModelPortfolioScreen(application: financeApp)
                    .assetCard(code: "INVALID")
                    .requireExistence()
                    .label
                    .contains("7"),
                "Count changed after invalid input '\(invalid)'"
            )
        }

        let editor = detail.openUpdateUnits()
        XCTAssertTrue(editor.currentUnitsLabel.requireExistence().label.hasPrefix("Current:"))
        editor.amountField.replaceText(with: "9")
        editor.cancel()
        XCTAssertTrue(AssetModelPortfolioScreen(application: financeApp)
            .assetCard(code: "INVALID").requireExistence().label.contains("7"))
        XCTAssertEqual(AssetModelPortfolioScreen(application: financeApp).summaryTotalVND.requireExistence().label, "₫700")
    }

    func testNoAddSubtractOrUnitHistoryElementsExist() {
        let portfolio = AssetModelPortfolioScreen(application: financeApp)
        portfolio.openAddAsset().create(code: "NOHIST", name: "No History", currency: "VND", price: "100")
        let detail = portfolio.openAsset(code: "NOHIST")
        detail.openUpdateUnits().saveExpectingDismissal(amount: "2")
        let refreshed = AssetModelPortfolioScreen(application: financeApp).openAsset(code: "NOHIST")
        refreshed.updateUnitsButton.requireExistence()

        for identifier in ["xq.asset.add-units", "xq.asset.subtract-units", "xq.asset.unit-transaction"] {
            XCTAssertFalse(
                financeApp.descendants(matching: .any)[identifier].exists,
                "Removed element '\(identifier)' should not exist"
            )
        }
        XCTAssertFalse(financeApp.buttons["Add Units"].exists)
        XCTAssertFalse(financeApp.buttons["Subtract Units"].exists)
        XCTAssertFalse(financeApp.staticTexts["Unit History"].exists)
    }

    func testUnitAndPriceChangesPersistAfterRelaunch() {
        var portfolio = AssetModelPortfolioScreen(application: financeApp)
        portfolio.openAddAsset().create(code: "RELAUNCH", name: "Persistent Asset", currency: "USD", price: "12")
        portfolio.openAsset(code: "RELAUNCH").openUpdateUnits().saveExpectingDismissal(amount: "4")

        _ = relaunchPreservingTestData()
        portfolio = AssetModelPortfolioScreen(application: financeApp)
        let detail = portfolio.openAsset(code: "RELAUNCH")
        XCTAssertTrue(portfolio.assetCard(code: "RELAUNCH").requireExistence().label.contains("4"))
        XCTAssertTrue(detail.revealPrice().requireExistence().label.contains("12"))
    }

    func testDeleteCancelPreservesAssetAndConfirmRemovesOnlySelectedAsset() {
        var portfolio = AssetModelPortfolioScreen(application: financeApp)
        portfolio.openAddAsset().create(code: "KEEP", name: "Keep Asset", currency: "VND")
        portfolio.openAddAsset().create(code: "REMOVE", name: "Remove Asset", currency: "VND")
        portfolio.openAsset(code: "REMOVE").delete(confirm: false)
        portfolio = AssetModelPortfolioScreen(application: financeApp)
        portfolio.assetCard(code: "REMOVE").requireExistence()
        portfolio.openAsset(code: "REMOVE").delete(confirm: true)
        portfolio = AssetModelPortfolioScreen(application: financeApp)
        XCTAssertTrue(portfolio.assetCard(code: "REMOVE").waitForNonExistence(timeout: 4))
        portfolio.assetCard(code: "KEEP").requireExistence()
    }

    func testAssetCardIsDirectlyTappableAndActionsAreNotSwipeOnly() {
        let portfolio = AssetModelPortfolioScreen(application: financeApp)
        portfolio.openAddAsset().create(code: "TAP", name: "Tap Asset", currency: "VND")
        let card = portfolio.assetCard(code: "TAP").requireExistence()
        XCTAssertTrue(card.isHittable)
        let detail = portfolio.openAsset(code: "TAP")
        detail.updateUnitsButton.requireExistence()
        detail.editPriceButton.requireExistence()
    }

    func testTappingExpandedAssetCardCollapsesActionsAndDetails() {
        let portfolio = AssetModelPortfolioScreen(application: financeApp)
        portfolio.openAddAsset().create(code: "TOGGLE", name: "Toggle Asset", currency: "VND")
        let detail = portfolio.openAsset(code: "TOGGLE")
        detail.updateUnitsButton.requireExistence()
        detail.code.requireExistence()

        portfolio.assetCard(code: "TOGGLE").tapWhenHittable()

        XCTAssertTrue(detail.updateUnitsButton.waitForNonExistence(timeout: 4))
        XCTAssertTrue(detail.code.waitForNonExistence(timeout: 4))
        portfolio.assetCard(code: "TOGGLE").requireExistence()
    }

    func testAccessibilityContractsExposeLabelsForSummaryAndAssetActions() {
        let portfolio = AssetModelPortfolioScreen(application: financeApp)
        portfolio.summaryTotalVND.requireExistence()
        portfolio.summaryExchangeRate.requireExistence()
        portfolio.addAssetButton.requireExistence()
        portfolio.openAddAsset().cancel()
        XCTAssertFalse(financeApp.buttons["Add Units"].exists)
    }

    func testUITestResetClearsOnlyDeterministicTestNamespace() {
        var portfolio = AssetModelPortfolioScreen(application: financeApp)
        portfolio.openAddAsset().create(code: "RESET", name: "Reset Asset", currency: "VND")

        _ = resetToCleanState()
        portfolio = AssetModelPortfolioScreen(application: financeApp)
        portfolio.emptyState.requireExistence()
        XCTAssertFalse(portfolio.assetCard(code: "RESET").exists)
    }
}
