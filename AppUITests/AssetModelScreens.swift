import XCTest
import XQXCUITestSupport

extension XCUIElement {
    /// Waits until `label` equals `expected`, then returns self. Fails with the actual label.
    @discardableResult
    func requireLabel(
        _ expected: String,
        timeout: TimeInterval = 8,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> XCUIElement {
        let predicate = NSPredicate(format: "label == %@", expected)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: self)
        let result = XCTWaiter.wait(for: [expectation], timeout: timeout)
        let actual = label
        XCTAssertEqual(
            result,
            .completed,
            "Expected label '\(expected)' within \(timeout)s, got '\(actual)'",
            file: file,
            line: line
        )
        return self
    }
}

enum AssetModelAccessibility {
    static let emptyState = "xq.portfolio.empty-state"
    static let addAsset = "xq.portfolio.add-asset"
    static let summaryTotalVND = "xq.portfolio.summary.total-vnd"
    static let summaryExchangeRate = "xq.portfolio.summary.exchange-rate"
    static let editExchangeRate = "xq.portfolio.summary.edit-exchange-rate"
    static let assetCode = "xq.asset.code"
    static let assetName = "xq.asset.name"
    static let assetCurrency = "xq.asset.currency"
    static let assetUnits = "xq.asset.units"
    static let assetPrice = "xq.asset.price"
    static let assetNativeTotal = "xq.asset.native-total"
    static let assetCard = "xq.asset.card"
    static let editPrice = "xq.asset.edit-price"
    static let priceEditorField = "xq.price-editor.price"
    static let priceEditorSave = "xq.price-editor.save"
    static let updateUnits = "xq.asset.update-units"
    static let deleteAsset = "xq.asset.delete"
    static let codeField = "xq.asset-editor.code"
    static let nameField = "xq.asset-editor.name"
    static let currencyPicker = "xq.asset-editor.currency"
    static let priceField = "xq.asset-editor.price"
    static let assetSave = "xq.asset-editor.save"
    static let unitAmountField = "xq.unit-editor.amount"
    static let unitSave = "xq.unit-editor.save"
    static let exchangeRateField = "xq.exchange-rate-editor.rate"
    static let exchangeRateSave = "xq.exchange-rate-editor.save"
    static let validationError = "xq.validation.error"
    static let persistenceError = "xq.persistence.error"
    static let dataUnavailable = "xq.persistence.data-unavailable"
    static let deleteConfirm = "xq.asset.delete-confirm"
    static let deleteCancel = "xq.asset.delete-cancel"
}

@MainActor
struct AssetModelPortfolioScreen: ScreenObject {
    let application: XCUIApplication

    var emptyState: XCUIElement { element(AssetModelAccessibility.emptyState) }
    var summaryTotalVND: XCUIElement { element(AssetModelAccessibility.summaryTotalVND) }
    var summaryExchangeRate: XCUIElement {
        revealPortfolioSummary()
        return element(AssetModelAccessibility.summaryExchangeRate)
    }
    var editExchangeRateButton: XCUIElement {
        application.buttons[AssetModelAccessibility.editExchangeRate].firstMatch
    }
    var addAssetButton: XCUIElement {
        application.buttons[AssetModelAccessibility.addAsset].firstMatch
    }

    func assetCard(code: String) -> XCUIElement {
        application.descendants(matching: .any)
            .matching(identifier: "\(AssetModelAccessibility.assetCard).\(code)")
            .firstMatch
    }

    func openAddAsset() -> AssetModelEditorScreen {
        addAssetButton.tapWhenHittable()
        let editor = AssetModelEditorScreen(application: application)
        if !editor.codeField.waitForExistence(timeout: 4) {
            // Sheet presentation can miss the first tap under Simulator load.
            addAssetButton.tapWhenHittable()
        }
        XCTAssertTrue(
            editor.codeField.waitForExistence(timeout: 8),
            "Expected asset editor sheet after Add Asset"
        )
        return editor
    }

    func openAsset(code: String) -> AssetModelDetailScreen {
        revealAsset(code: code)
        let card = assetCard(code: code)
        guard card.exists else {
            XCTFail(
                "Expected asset card '\(AssetModelAccessibility.assetCard).\(code)' after revealAsset; refusing bare '\(AssetModelAccessibility.assetCard)' fallback"
            )
            return AssetModelDetailScreen(application: application)
        }
        if (card.value as? String) != "expanded" {
            card.tapWhenHittable()
        }
        return AssetModelDetailScreen(application: application)
    }

    func openExchangeRate() -> AssetModelExchangeRateScreen {
        revealSummary()
        tapEditExchangeRate()
        return AssetModelExchangeRateScreen(application: application)
    }

    /// Scrolls the portfolio list toward the header (summary / Edit Rate).
    @discardableResult
    func scrollPortfolioToTop(maxSwipes: Int = 14) -> Self {
        let totalVND = element(AssetModelAccessibility.summaryTotalVND)
        let summary = element(AssetModelAccessibility.summaryExchangeRate)
        let editRate = editExchangeRateButton
        for _ in 0..<maxSwipes
            where !totalVND.isHittable && !summary.isHittable && !editRate.isHittable
        {
            if portfolioScrollContainer.exists {
                portfolioScrollContainer.swipeDown(velocity: .fast)
            } else {
                application.swipeDown(velocity: .fast)
            }
        }
        return self
    }

    /// Scrolls toward the portfolio header until the summary exists or Edit Rate is hittable.
    @discardableResult
    func revealPortfolioSummary(timeout: TimeInterval = 12) -> Self {
        scrollPortfolioToTop()
        let summary = element(AssetModelAccessibility.summaryExchangeRate)
        let totalVND = element(AssetModelAccessibility.summaryTotalVND)
        if editExchangeRateButton.isHittable || summary.isHittable || totalVND.isHittable {
            return self
        }
        let summaryVisible = summary.waitForExistence(timeout: timeout)
        let totalVisible = totalVND.waitForExistence(timeout: summaryVisible ? 0 : 2)
        XCTAssertTrue(
            summaryVisible || totalVisible,
            "Expected portfolio header after scrolling toward top"
        )
        return self
    }

    /// Scrolls toward the portfolio header until Edit Rate is hittable.
    @discardableResult
    func revealSummary(timeout: TimeInterval = 12) -> Self {
        revealPortfolioSummary(timeout: timeout)
        let editRate = editExchangeRateButton
        if editRate.isHittable {
            return self
        }
        let predicate = NSPredicate(format: "isHittable == true")
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: editRate)
        let result = XCTWaiter.wait(for: [expectation], timeout: timeout)
        if result == .completed {
            return self
        }
        scrollPortfolioToTop()
        let retry = XCTWaiter.wait(for: [expectation], timeout: 4)
        XCTAssertEqual(
            retry,
            .completed,
            "Expected Edit Rate to become hittable after revealSummary"
        )
        return self
    }

    private var portfolioScrollContainer: XCUIElement {
        let table = application.tables.firstMatch
        if table.exists { return table }
        let collection = application.collectionViews.firstMatch
        if collection.exists { return collection }
        return application.scrollViews.firstMatch
    }

    private func tapEditExchangeRate() {
        let editRate = editExchangeRateButton
        if editRate.isHittable {
            editRate.tapWhenHittable()
            return
        }
        XCTAssertTrue(editRate.exists, "Expected Edit Rate control in portfolio header")
        editRate.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    /// Scrolls the list until the asset card exists and is hittable (bounded swipes).
    /// Recovers from unit-editor `swipeUp` first (toward header), then scrolls down if needed.
    @discardableResult
    func revealAsset(code: String, timeout: TimeInterval = 8) -> Self {
        let card = assetCard(code: code)
        for _ in 0..<4 where !card.exists || !card.isHittable {
            application.swipeDown()
        }
        for _ in 0..<8 where !card.exists || !card.isHittable {
            application.swipeUp()
        }
        let predicate = NSPredicate(format: "exists == true AND isHittable == true")
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: card)
        let result = XCTWaiter.wait(for: [expectation], timeout: timeout)
        XCTAssertEqual(
            result,
            .completed,
            "Expected asset card '\(code)' to become hittable after revealAsset"
        )
        return self
    }

    private func element(_ identifier: String) -> XCUIElement {
        application.descendants(matching: .any)[identifier].firstMatch
    }
}

@MainActor
struct AssetModelEditorScreen: ScreenObject {
    let application: XCUIApplication

    var codeField: XCUIElement { application.textFields[AssetModelAccessibility.codeField] }
    var nameField: XCUIElement { application.textFields[AssetModelAccessibility.nameField] }
    var currencyPicker: XCUIElement {
        application.descendants(matching: .any)[AssetModelAccessibility.currencyPicker]
    }
    var priceField: XCUIElement { application.textFields[AssetModelAccessibility.priceField] }
    var saveButton: XCUIElement { application.buttons[AssetModelAccessibility.assetSave] }

    func create(code: String, name: String, currency: String, price: String = "0") {
        replaceFocused(codeField, with: code)
        replaceFocused(nameField, with: name)
        currencyPicker.tapWhenHittable()
        application.buttons[currency].firstMatch.tapWhenHittable()
        // Currency menu dismissal races keyboard focus on the price field.
        replaceFocused(priceField, with: price)
        saveButton.tapWhenHittable()
        // Successful saves dismiss the sheet; validation failures keep it open (CHAR-07).
        let validation = application.descendants(matching: .any)[AssetModelAccessibility.validationError]
        let dismissed = codeField.waitForNonExistence(timeout: 8)
        if !dismissed {
            XCTAssertTrue(
                validation.waitForExistence(timeout: 4),
                "Expected asset editor to dismiss after save or surface validation"
            )
        }
    }

    /// Taps until the field owns keyboard focus, then clears and types (H1-style settle waits).
    private func replaceFocused(_ field: XCUIElement, with value: String) {
        field.requireExistence()
        let focused = NSPredicate(format: "hasKeyboardFocus == true")
        var focusedOK = false
        for _ in 0..<4 {
            field.tapWhenHittable()
            let result = XCTWaiter.wait(
                for: [XCTNSPredicateExpectation(predicate: focused, object: field)],
                timeout: 2
            )
            if result == .completed {
                focusedOK = true
                break
            }
        }
        XCTAssertTrue(focusedOK, "Expected text field to gain keyboard focus")
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 256))
        field.typeText(value)
    }

    func cancel() {
        application.buttons["Cancel"].tapWhenHittable()
    }
}

@MainActor
struct AssetModelDetailScreen: ScreenObject {
    let application: XCUIApplication

    var code: XCUIElement { application.staticTexts[AssetModelAccessibility.assetCode] }
    var units: XCUIElement { application.descendants(matching: .any)[AssetModelAccessibility.assetUnits] }
    var price: XCUIElement { application.descendants(matching: .any)[AssetModelAccessibility.assetPrice] }
    /// The Price row sits below the fold on small screens (e.g. iPhone SE); scroll it into view first.
    func revealPrice() -> XCUIElement {
        scrollUntilHittable(price)
        return price
    }
    var nativeTotal: XCUIElement {
        application.descendants(matching: .any)[AssetModelAccessibility.assetNativeTotal]
    }
    var editPriceButton: XCUIElement { application.buttons[AssetModelAccessibility.editPrice] }
    /// The detail button and the quick action share one identifier; prefer whichever is hittable.
    var updateUnitsButton: XCUIElement {
        let matches = application.buttons.matching(identifier: AssetModelAccessibility.updateUnits)
        for index in 0..<matches.count where matches.element(boundBy: index).isHittable {
            return matches.element(boundBy: index)
        }
        return matches.firstMatch
    }
    var deleteButton: XCUIElement { application.buttons[AssetModelAccessibility.deleteAsset] }

    func openUpdateUnits() -> AssetModelUnitEditorScreen {
        scrollUntilHittable(updateUnitsButton)
        updateUnitsButton.tapWhenHittable()
        return AssetModelUnitEditorScreen(application: application)
    }

    func openPriceEditor() -> AssetModelPriceEditorScreen {
        let matchingButtons = application.buttons.matching(
            identifier: AssetModelAccessibility.editPrice
        )
        let hittableButton = (0..<matchingButtons.count)
            .map { matchingButtons.element(boundBy: $0) }
            .first(where: { $0.isHittable })
        XCTAssertNotNil(hittableButton, "Expected a visible Edit Price button")
        hittableButton?.tap()
        return AssetModelPriceEditorScreen(application: application)
    }

    func delete(confirm: Bool) {
        let matchingButtons = application.buttons.matching(
            identifier: AssetModelAccessibility.deleteAsset
        )
        let hittableButton = (0..<matchingButtons.count)
            .map { matchingButtons.element(boundBy: $0) }
            .first(where: { $0.isHittable })
        XCTAssertNotNil(hittableButton, "Expected a visible Delete Asset button")
        hittableButton?.tap()
        let alert = application.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 8), "Expected delete confirmation alert")
        tapAlertButton(confirm ? "Delete Asset" : "Cancel", in: alert)
        // Async present delay + alert teardown: wait before asserting portfolio state.
        XCTAssertTrue(
            alert.waitForNonExistence(timeout: 8),
            "Expected delete confirmation alert to dismiss"
        )
        let confirmButton = application.buttons[AssetModelAccessibility.deleteConfirm]
        if confirmButton.exists {
            XCTAssertTrue(
                confirmButton.waitForNonExistence(timeout: 4),
                "Expected delete-confirm control to leave hierarchy after alert dismiss"
            )
        }
    }

    private func scrollUntilHittable(_ element: XCUIElement) {
        let collectionView = application.collectionViews.firstMatch
        let scrollContainer = collectionView.exists ? collectionView : application.scrollViews.firstMatch
        XCTAssertTrue(scrollContainer.exists, "Expected a scrollable asset detail container")
        for _ in 0..<8 where !element.isHittable {
            application.swipeUp()
        }
        XCTAssertTrue(element.isHittable, "Expected element to become hittable after scrolling")
    }

    private func tapAlertButton(_ label: String, in alert: XCUIElement) {
        let alertButton = alert.buttons[label]
        if alertButton.waitForExistence(timeout: 2) {
            alertButton.tapWhenHittable()
            return
        }

        // SwiftUI may expose alert actions in the application button tree on a physical device.
        application.buttons[label].tapWhenHittable(timeout: 6)
    }
}

@MainActor
struct AssetModelPriceEditorScreen: ScreenObject {
    let application: XCUIApplication

    var priceField: XCUIElement { application.textFields[AssetModelAccessibility.priceEditorField] }
    var saveButton: XCUIElement { application.buttons[AssetModelAccessibility.priceEditorSave] }

    func save(price: String) {
        priceField.replaceText(with: price)
        saveButton.tapWhenHittable()
    }
}

@MainActor
struct AssetModelUnitEditorScreen: ScreenObject {
    let application: XCUIApplication

    var amountField: XCUIElement { application.textFields[AssetModelAccessibility.unitAmountField] }
    var saveButton: XCUIElement { application.buttons[AssetModelAccessibility.unitSave] }
    /// "Current: N units" text below the field. Found by label because it has no identifier.
    var currentUnitsLabel: XCUIElement {
        application.staticTexts
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Current:"))
            .firstMatch
    }

    /// The field is prefilled with the current count. `replaceText` clears it (256 deletes)
    /// before typing, the same way the price editor does.
    func save(amount: String) {
        amountField.replaceText(with: amount)
        saveButton.tapWhenHittable()
    }

    func cancel() {
        application.buttons["Cancel"].tapWhenHittable()
    }

    /// Saves and waits for the amount field (sheet) to leave the hierarchy.
    func saveExpectingDismissal(amount: String, timeout: TimeInterval = 8) {
        save(amount: amount)
        XCTAssertTrue(
            amountField.waitForNonExistence(timeout: timeout),
            "Expected unit editor sheet to dismiss after save"
        )
    }
}

@MainActor
struct AssetModelExchangeRateScreen: ScreenObject {
    let application: XCUIApplication

    var rateField: XCUIElement { application.textFields[AssetModelAccessibility.exchangeRateField] }
    var saveButton: XCUIElement { application.buttons[AssetModelAccessibility.exchangeRateSave] }

    func save(rate: String) {
        rateField.replaceText(with: rate)
        saveButton.tapWhenHittable()
    }

    /// Saves and waits for the rate field (sheet) to leave the hierarchy.
    func saveExpectingDismissal(rate: String, timeout: TimeInterval = 8) {
        save(rate: rate)
        XCTAssertTrue(
            rateField.waitForNonExistence(timeout: timeout),
            "Expected exchange-rate sheet to dismiss after save"
        )
    }

    func cancel() {
        application.buttons["Cancel"].tapWhenHittable()
    }
}
