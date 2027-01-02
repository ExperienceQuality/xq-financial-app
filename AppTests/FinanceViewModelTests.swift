import FinanceCore
import XCTest
@testable import ios_xq_finance_app

@MainActor
final class FinanceViewModelTests: XCTestCase {
    func testPortfolioSnapshotTotalsMatchStoreAndExpandIsNotRoute() throws {
        let persistence = InMemoryFinancePersistence()
        let store = try FinanceStore(persistence: persistence)
        let coordinator = RecordingFinanceCoordinator()
        let viewModel = FinancePortfolioViewModel(store: store, coordinator: coordinator)
        let assetID = UUID()
        try store.send(.createAsset(
            id: assetID,
            code: "ABC",
            name: "Asset",
            currency: .usd,
            price: 100
        ))
        try store.send(.setUnits(assetID: assetID, units: 2))

        XCTAssertEqual(viewModel.store.snapshot.assets.count, store.snapshot.assets.count)
        XCTAssertEqual(viewModel.store.asset(id: assetID)?.units, 2)
        XCTAssertEqual(
            viewModel.store.snapshot.totalValueInVND,
            store.snapshot.totalValueInVND
        )
        XCTAssertEqual(store.snapshot.exchangeRateUSDToVND, 25_500)
        XCTAssertEqual(store.snapshot.totalValueInVND, 5_100_000)

        viewModel.toggleSelection(assetID: assetID)
        XCTAssertEqual(viewModel.selectedAssetID, assetID)
        viewModel.toggleSelection(assetID: assetID)
        XCTAssertNil(viewModel.selectedAssetID)
        XCTAssertTrue(coordinator.path.isEmpty)
    }

    func testDeleteNotSentUntilCoordinatorConfirmed() throws {
        let persistence = InMemoryFinancePersistence()
        let store = try FinanceStore(persistence: persistence)
        let coordinator = RecordingFinanceCoordinator()
        let viewModel = FinancePortfolioViewModel(store: store, coordinator: coordinator)
        let assetID = UUID()
        try store.send(.createAsset(
            id: assetID,
            code: "DEL",
            name: "Delete Me",
            currency: .vnd,
            price: 1
        ))
        let asset = try XCTUnwrap(store.asset(id: assetID))

        viewModel.requestDelete(asset)
        XCTAssertEqual(coordinator.confirmDeleteCalls.count, 1)
        XCTAssertEqual(store.snapshot.assets.count, 1)

        viewModel.performConfirmedDelete(assetID: assetID)
        XCTAssertTrue(store.snapshot.assets.isEmpty)
        XCTAssertEqual(coordinator.dismissAlertCalls, 1)
    }

    func testAssetEditorValidatesAndCreates() throws {
        let persistence = InMemoryFinancePersistence()
        let store = try FinanceStore(persistence: persistence)
        let coordinator = RecordingFinanceCoordinator()
        let viewModel = AssetEditorViewModel(store: store, coordinator: coordinator)

        viewModel.code = "  "
        viewModel.name = "Name"
        viewModel.save()
        XCTAssertNotNil(viewModel.errorMessage)
        XCTAssertTrue(store.snapshot.assets.isEmpty)
        XCTAssertEqual(coordinator.dismissSheetCalls, 0)

        viewModel.code = "OK"
        viewModel.name = "   "
        viewModel.save()
        XCTAssertNotNil(viewModel.errorMessage)
        XCTAssertTrue(store.snapshot.assets.isEmpty)
        XCTAssertEqual(coordinator.dismissSheetCalls, 0)

        viewModel.code = "NEG"
        viewModel.name = "Negative"
        viewModel.price = "-1"
        viewModel.save()
        XCTAssertEqual(viewModel.errorMessage, FinanceStoreError.assetPriceInvalid.errorDescription)
        XCTAssertTrue(store.snapshot.assets.isEmpty)

        viewModel.price = "nan"
        viewModel.save()
        XCTAssertEqual(viewModel.errorMessage, FinanceStoreError.assetPriceInvalid.errorDescription)
        XCTAssertTrue(store.snapshot.assets.isEmpty)

        viewModel.price = "inf"
        viewModel.save()
        XCTAssertEqual(viewModel.errorMessage, FinanceStoreError.assetPriceInvalid.errorDescription)
        XCTAssertTrue(store.snapshot.assets.isEmpty)

        viewModel.code = "usd"
        viewModel.name = " Dollar "
        viewModel.price = "12,5"
        viewModel.save()
        XCTAssertEqual(store.snapshot.assets.first?.code, "USD")
        XCTAssertEqual(store.snapshot.assets.first?.name, "Dollar")
        XCTAssertEqual(store.snapshot.assets.first?.price, 12.5)
        XCTAssertEqual(coordinator.dismissSheetCalls, 1)

        let zeroVM = AssetEditorViewModel(store: store, coordinator: coordinator)
        zeroVM.code = "ZERO"
        zeroVM.name = "Zero"
        zeroVM.price = "0"
        zeroVM.save()
        let zeroAsset = try XCTUnwrap(store.snapshot.assets.first { $0.code == "ZERO" })
        XCTAssertEqual(zeroAsset.price, 0)
        XCTAssertEqual(coordinator.dismissSheetCalls, 2)
    }

    func testPriceEditorKeepsUnitsAndRejectsInvalid() throws {
        let persistence = InMemoryFinancePersistence()
        let store = try FinanceStore(persistence: persistence)
        let coordinator = RecordingFinanceCoordinator()
        let assetID = UUID()
        try store.send(.createAsset(
            id: assetID,
            code: "P",
            name: "Priced",
            currency: .usd,
            price: 10
        ))
        try store.send(.setUnits(assetID: assetID, units: 2))
        let viewModel = PriceEditorViewModel(
            store: store,
            assetID: assetID,
            coordinator: coordinator
        )
        viewModel.price = "12,5"
        viewModel.save()
        XCTAssertEqual(store.asset(id: assetID)?.price, 12.5)
        XCTAssertEqual(store.asset(id: assetID)?.units, 2)
        XCTAssertEqual(coordinator.dismissSheetCalls, 1)

        viewModel.price = "-3"
        viewModel.save()
        XCTAssertEqual(viewModel.errorMessage, FinanceStoreError.assetPriceInvalid.errorDescription)
        XCTAssertEqual(store.asset(id: assetID)?.price, 12.5)
        XCTAssertEqual(coordinator.dismissSheetCalls, 1)

        viewModel.price = "not-a-number"
        viewModel.save()
        XCTAssertEqual(viewModel.errorMessage, FinanceStoreError.assetPriceInvalid.errorDescription)
        XCTAssertEqual(store.asset(id: assetID)?.price, 12.5)

        let missing = PriceEditorViewModel(
            store: store,
            assetID: UUID(),
            coordinator: coordinator
        )
        missing.price = "1"
        missing.save()
        XCTAssertEqual(missing.errorMessage, FinanceStoreError.assetPriceInvalid.errorDescription)
        XCTAssertEqual(coordinator.dismissSheetCalls, 1)
    }

    func testUnitEditorPrefillsCurrentUnitsAndSetsAbsoluteCount() throws {
        let persistence = InMemoryFinancePersistence()
        let store = try FinanceStore(persistence: persistence)
        let coordinator = RecordingFinanceCoordinator()
        let assetID = UUID()
        try store.send(.createAsset(
            id: assetID,
            code: "U",
            name: "Units",
            currency: .vnd,
            price: 100
        ))
        try store.send(.setUnits(assetID: assetID, units: 10))

        let viewModel = UnitEditorViewModel(
            store: store,
            assetID: assetID,
            coordinator: coordinator
        )
        XCTAssertEqual(viewModel.amount, "10")
        XCTAssertEqual(viewModel.currentUnits, 10)
        XCTAssertNil(viewModel.errorMessage)

        viewModel.amount = "25"
        viewModel.save()
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertEqual(store.asset(id: assetID)?.units, 25)
        XCTAssertEqual(coordinator.dismissSheetCalls, 1)

        let lowerVM = UnitEditorViewModel(
            store: store,
            assetID: assetID,
            coordinator: coordinator
        )
        XCTAssertEqual(lowerVM.amount, "25")
        lowerVM.amount = "3"
        lowerVM.save()
        XCTAssertEqual(store.asset(id: assetID)?.units, 3)
        XCTAssertEqual(coordinator.dismissSheetCalls, 2)
    }

    func testUnitEditorAcceptsZeroAndKeepsAssetInList() throws {
        let persistence = InMemoryFinancePersistence()
        let store = try FinanceStore(persistence: persistence)
        let coordinator = RecordingFinanceCoordinator()
        let assetID = UUID()
        try store.send(.createAsset(
            id: assetID,
            code: "Z",
            name: "Zero Units",
            currency: .usd,
            price: 1
        ))
        try store.send(.setUnits(assetID: assetID, units: 5))

        let viewModel = UnitEditorViewModel(
            store: store,
            assetID: assetID,
            coordinator: coordinator
        )
        viewModel.amount = "0"
        viewModel.save()
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertEqual(store.asset(id: assetID)?.units, 0)
        XCTAssertEqual(store.snapshot.assets.count, 1)
        XCTAssertEqual(coordinator.dismissSheetCalls, 1)
    }

    func testUnitEditorAcceptsCommaDecimalAndSmallDecimals() throws {
        let persistence = InMemoryFinancePersistence()
        let store = try FinanceStore(persistence: persistence)
        let coordinator = RecordingFinanceCoordinator()
        let assetID = UUID()
        try store.send(.createAsset(
            id: assetID,
            code: "D",
            name: "Decimal",
            currency: .usd,
            price: 1
        ))

        let viewModel = UnitEditorViewModel(
            store: store,
            assetID: assetID,
            coordinator: coordinator
        )
        viewModel.amount = "2,5"
        viewModel.save()
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertEqual(store.asset(id: assetID)?.units, 2.5)

        viewModel.amount = "0.00012"
        viewModel.save()
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertEqual(store.asset(id: assetID)?.units, 0.00012)
        XCTAssertEqual(coordinator.dismissSheetCalls, 2)
    }

    func testUnitEditorRejectsInvalidInputAndLeavesCountUnchanged() throws {
        let persistence = InMemoryFinancePersistence()
        let store = try FinanceStore(persistence: persistence)
        let coordinator = RecordingFinanceCoordinator()
        let assetID = UUID()
        try store.send(.createAsset(
            id: assetID,
            code: "U",
            name: "Units",
            currency: .vnd,
            price: 100
        ))
        try store.send(.setUnits(assetID: assetID, units: 10))
        let saves = persistence.savedSnapshots.count

        for input in ["-3", "", "abc", "nan", "inf"] {
            let viewModel = UnitEditorViewModel(
                store: store,
                assetID: assetID,
                coordinator: coordinator
            )
            viewModel.amount = input
            viewModel.save()
            XCTAssertEqual(
                viewModel.errorMessage,
                FinanceStoreError.unitsInvalid.errorDescription,
                "input: \(input)"
            )
            XCTAssertEqual(store.asset(id: assetID)?.units, 10, "input: \(input)")
        }
        XCTAssertEqual(persistence.savedSnapshots.count, saves)
        XCTAssertEqual(coordinator.dismissSheetCalls, 0)
    }

    func testUnitEditorUntouchedPrefillKeepsFullPrecision() throws {
        let persistence = InMemoryFinancePersistence()
        let store = try FinanceStore(persistence: persistence)
        let coordinator = RecordingFinanceCoordinator()
        let assetID = UUID()
        try store.send(.createAsset(
            id: assetID,
            code: "P",
            name: "Precise",
            currency: .usd,
            price: 1
        ))
        try store.send(.setUnits(assetID: assetID, units: 0.00012345678))

        let viewModel = UnitEditorViewModel(
            store: store,
            assetID: assetID,
            coordinator: coordinator
        )
        XCTAssertEqual(viewModel.amount.decimalInput, 0.000123)
        viewModel.save()
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertEqual(store.asset(id: assetID)?.units, 0.00012345678)
        XCTAssertEqual(coordinator.dismissSheetCalls, 1)
    }

    func testExchangeRateEditorRejectsInvalid() throws {
        let persistence = InMemoryFinancePersistence()
        let store = try FinanceStore(persistence: persistence)
        let coordinator = RecordingFinanceCoordinator()
        let viewModel = ExchangeRateEditorViewModel(store: store, coordinator: coordinator)
        let prior = store.snapshot.exchangeRateUSDToVND
        XCTAssertEqual(prior, 25_500)

        viewModel.rate = "0"
        viewModel.save()
        XCTAssertNotNil(viewModel.errorMessage)
        XCTAssertEqual(store.snapshot.exchangeRateUSDToVND, prior)
        XCTAssertEqual(coordinator.dismissSheetCalls, 0)

        viewModel.rate = "nan"
        viewModel.save()
        XCTAssertEqual(viewModel.errorMessage, FinanceStoreError.exchangeRateInvalid.errorDescription)
        XCTAssertEqual(store.snapshot.exchangeRateUSDToVND, prior)

        viewModel.rate = "inf"
        viewModel.save()
        XCTAssertEqual(viewModel.errorMessage, FinanceStoreError.exchangeRateInvalid.errorDescription)
        XCTAssertEqual(store.snapshot.exchangeRateUSDToVND, prior)
    }

    func testExchangeRateDefaultAndFractionalUSDContribution() throws {
        let persistence = InMemoryFinancePersistence()
        let store = try FinanceStore(persistence: persistence)
        let coordinator = RecordingFinanceCoordinator()
        let fracID = UUID()
        try store.send(.createAsset(
            id: fracID,
            code: "FRAC",
            name: "Fractional",
            currency: .usd,
            price: 12.5
        ))
        try store.send(.setUnits(assetID: fracID, units: 2.5))

        XCTAssertEqual(store.snapshot.exchangeRateUSDToVND, 25_500)
        // 12.5 * 2.5 * 25_500 = 796_875
        XCTAssertEqual(store.snapshot.totalValueInVND, 796_875)
        XCTAssertEqual(
            store.asset(id: fracID)?.valueInVND(exchangeRateUSDToVND: 25_500),
            796_875
        )

        let viewModel = ExchangeRateEditorViewModel(store: store, coordinator: coordinator)
        XCTAssertEqual(viewModel.rate, 25_500.plainNumber)
        viewModel.rate = "26000"
        viewModel.save()
        XCTAssertEqual(store.snapshot.totalValueInVND, 12.5 * 2.5 * 26_000)
        XCTAssertEqual(coordinator.dismissSheetCalls, 1)
    }

    func testExchangeRateEditorRecalculatesUSDContributionButNotVNDAsset() throws {
        let persistence = InMemoryFinancePersistence()
        let store = try FinanceStore(persistence: persistence)
        let coordinator = RecordingFinanceCoordinator()
        let usdID = UUID()
        let vndID = UUID()
        try store.send(.createAsset(
            id: usdID,
            code: "USD",
            name: "Dollar Asset",
            currency: .usd,
            price: 100
        ))
        try store.send(.setUnits(assetID: usdID, units: 2))
        try store.send(.createAsset(
            id: vndID,
            code: "VND",
            name: "Dong Asset",
            currency: .vnd,
            price: 100_000
        ))
        try store.send(.setUnits(assetID: vndID, units: 3))

        let viewModel = ExchangeRateEditorViewModel(store: store, coordinator: coordinator)
        viewModel.rate = "25000"
        viewModel.save()
        XCTAssertEqual(store.snapshot.totalValueInVND, 5_300_000)
        XCTAssertEqual(
            store.asset(id: usdID)?.valueInVND(exchangeRateUSDToVND: store.snapshot.exchangeRateUSDToVND),
            5_000_000
        )
        XCTAssertEqual(
            store.asset(id: vndID)?.valueInVND(exchangeRateUSDToVND: store.snapshot.exchangeRateUSDToVND),
            300_000
        )
        XCTAssertEqual(coordinator.dismissSheetCalls, 1)

        viewModel.rate = "26000"
        viewModel.save()
        XCTAssertEqual(store.snapshot.totalValueInVND, 5_500_000)
        XCTAssertEqual(
            store.asset(id: usdID)?.valueInVND(exchangeRateUSDToVND: store.snapshot.exchangeRateUSDToVND),
            5_200_000
        )
        XCTAssertEqual(
            store.asset(id: vndID)?.valueInVND(exchangeRateUSDToVND: store.snapshot.exchangeRateUSDToVND),
            300_000
        )
        XCTAssertEqual(coordinator.dismissSheetCalls, 2)
    }
}

@MainActor
private final class RecordingFinanceCoordinator: FinanceCoordinating {
    var path: [FinanceRoute] = []
    var confirmDeleteCalls: [FinancialAsset] = []
    var presentErrorCalls: [String] = []
    var dismissSheetCalls = 0
    var dismissAlertCalls = 0

    func showAddAsset() {}
    func showEditPrice(assetID: UUID) {}
    func showUnits(assetID: UUID) {}
    func showExchangeRate() {}
    func dismissSheet() { dismissSheetCalls += 1 }
    func confirmDelete(asset: FinancialAsset) { confirmDeleteCalls.append(asset) }
    func presentError(_ message: String) { presentErrorCalls.append(message) }
    func dismissAlert() { dismissAlertCalls += 1 }
}
