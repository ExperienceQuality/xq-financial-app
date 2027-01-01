import Foundation
import XCTest
@testable import FinanceCore

final class FinanceStoreTests: XCTestCase {
    func testFinanceUITestResetIgnoresFitnessResetFlag() {
        XCTAssertFalse(FinanceStorage.shouldReset(arguments: [
            "app",
            "--xq-ui-testing",
            "--xq-fitness-ui-testing-reset"
        ]))
        XCTAssertTrue(FinanceStorage.shouldReset(arguments: [
            "app",
            "--xq-ui-testing",
            "--xq-ui-testing-reset"
        ]))
    }

    func testCreateAssetsAndCalculatePortfolioInVND() throws {
        let persistence = InMemoryFinancePersistence()
        let store = try FinanceStore(persistence: persistence)
        let usdID = UUID()
        let vndID = UUID()

        try store.send(.updateExchangeRate(25_000))
        try store.send(.createAsset(
            id: usdID,
            code: " usd ",
            name: " Dollar Asset ",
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

        XCTAssertEqual(store.asset(id: usdID)?.code, "USD")
        XCTAssertEqual(store.asset(id: usdID)?.name, "Dollar Asset")
        XCTAssertEqual(store.snapshot.totalValueInVND, 5_300_000)
    }

    func testSetUnitsReplacesCountUpAndDown() throws {
        let persistence = InMemoryFinancePersistence()
        let store = try FinanceStore(persistence: persistence)
        let assetID = UUID()
        try store.send(.createAsset(
            id: assetID,
            code: "UNIT",
            name: "Unit Asset",
            currency: .vnd,
            price: 100
        ))
        try store.send(.setUnits(assetID: assetID, units: 10))
        XCTAssertEqual(store.asset(id: assetID)?.units, 10)

        try store.send(.setUnits(assetID: assetID, units: 25))
        XCTAssertEqual(store.asset(id: assetID)?.units, 25)

        try store.send(.setUnits(assetID: assetID, units: 3))
        XCTAssertEqual(store.asset(id: assetID)?.units, 3)
        XCTAssertEqual(store.snapshot.totalValueInVND, 300)
        // One save for createAsset and one per setUnits.
        XCTAssertEqual(persistence.savedSnapshots.count, 4)
    }

    func testSetUnitsAcceptsZeroNegativeZeroAndSmallDecimals() throws {
        let store = try FinanceStore(persistence: InMemoryFinancePersistence())
        let assetID = UUID()
        try store.send(.createAsset(
            id: assetID,
            code: "DEC",
            name: "Decimal",
            currency: .usd,
            price: 1
        ))

        try store.send(.setUnits(assetID: assetID, units: 0.00012))
        XCTAssertEqual(store.asset(id: assetID)?.units, 0.00012)

        try store.send(.setUnits(assetID: assetID, units: 2.5))
        XCTAssertEqual(store.asset(id: assetID)?.units, 2.5)

        try store.send(.setUnits(assetID: assetID, units: 0))
        XCTAssertEqual(store.asset(id: assetID)?.units, 0)
        XCTAssertEqual(store.asset(id: assetID)?.valueInVND(exchangeRateUSDToVND: 25_500), 0)
        XCTAssertNotNil(store.asset(id: assetID), "Zero units keeps the asset in the portfolio")

        try store.send(.setUnits(assetID: assetID, units: -0.0))
        XCTAssertEqual(store.asset(id: assetID)?.units, 0)
        XCTAssertEqual(store.asset(id: assetID)?.units.sign, .plus, "-0 is stored as 0")
    }

    func testSetUnitsRejectsInvalidValuesAndUnknownAssetWithoutSaving() throws {
        let persistence = InMemoryFinancePersistence()
        let store = try FinanceStore(persistence: persistence)
        let assetID = UUID()
        try store.send(.createAsset(
            id: assetID,
            code: "BAD",
            name: "Bad Input",
            currency: .usd,
            price: 1
        ))
        try store.send(.setUnits(assetID: assetID, units: 4))
        let savesBeforeRejection = persistence.savedSnapshots.count

        for invalid in [-1, -0.0001, Double.nan, Double.infinity, -Double.infinity] {
            XCTAssertThrowsError(
                try store.send(.setUnits(assetID: assetID, units: invalid))
            ) { error in
                XCTAssertEqual(error as? FinanceStoreError, .unitsInvalid)
            }
            XCTAssertEqual(store.asset(id: assetID)?.units, 4)
        }

        XCTAssertThrowsError(
            try store.send(.setUnits(assetID: UUID(), units: 1))
        ) { error in
            XCTAssertEqual(error as? FinanceStoreError, .assetNotFound)
        }

        XCTAssertEqual(store.asset(id: assetID)?.units, 4)
        XCTAssertEqual(persistence.savedSnapshots.count, savesBeforeRejection)
    }

    func testFailedPersistenceDoesNotPublishCandidate() throws {
        let persistence = InMemoryFinancePersistence(saveError: TestFailure.expected)
        let store = try FinanceStore(persistence: persistence)

        XCTAssertThrowsError(
            try store.send(.createAsset(
                id: UUID(),
                code: "FAIL",
                name: "Failure",
                currency: .usd,
                price: 1
            ))
        )
        XCTAssertTrue(store.snapshot.assets.isEmpty)
    }

    func testFailedSaveLeavesInMemoryUnitsUnchanged() throws {
        let persistence = InMemoryFinancePersistence()
        let store = try FinanceStore(persistence: persistence)
        let assetID = UUID()
        try store.send(.createAsset(
            id: assetID,
            code: "KEEP",
            name: "Keep Count",
            currency: .usd,
            price: 1
        ))
        try store.send(.setUnits(assetID: assetID, units: 10))

        persistence.saveError = TestFailure.expected
        XCTAssertThrowsError(try store.send(.setUnits(assetID: assetID, units: 3)))

        XCTAssertEqual(store.asset(id: assetID)?.units, 10)
        XCTAssertEqual(persistence.snapshot?.assets.first?.units, 10)
    }

    func testUpdateAssetPreservesUnits() throws {
        let persistence = InMemoryFinancePersistence()
        let store = try FinanceStore(persistence: persistence)
        let assetID = UUID()
        try store.send(.createAsset(
            id: assetID,
            code: "PRICE",
            name: "Price Edit",
            currency: .usd,
            price: 5
        ))
        try store.send(.setUnits(assetID: assetID, units: 7.5))

        try store.send(.updateAsset(
            assetID: assetID,
            code: "PRICE2",
            name: "Renamed",
            currency: .vnd,
            price: 9
        ))

        let asset = try XCTUnwrap(store.asset(id: assetID))
        XCTAssertEqual(asset.units, 7.5)
        XCTAssertEqual(asset.price, 9)
        XCTAssertEqual(asset.code, "PRICE2")
    }

    func testValidationRejectsNonFiniteAndNonPositiveInputs() throws {
        let store = try FinanceStore(persistence: InMemoryFinancePersistence())
        let assetID = UUID()

        XCTAssertThrowsError(
            try store.send(.createAsset(
                id: assetID,
                code: "A",
                name: "Asset",
                currency: .usd,
                price: .infinity
            ))
        )
        XCTAssertThrowsError(try store.send(.updateExchangeRate(0)))
        XCTAssertThrowsError(try store.send(.updateExchangeRate(.nan)))
    }

    /// CHAR-05: default rate, fractional USD math, price 0, zero count, rejects.
    func testCharacterizationFinancialAccuracyBoundaries() throws {
        let persistence = InMemoryFinancePersistence()
        let store = try FinanceStore(persistence: persistence)
        XCTAssertEqual(store.snapshot.exchangeRateUSDToVND, FinancialSnapshot.defaultExchangeRateUSDToVND)
        XCTAssertEqual(FinancialSnapshot.defaultExchangeRateUSDToVND, 25_500)

        let zeroPriceID = UUID()
        try store.send(.createAsset(
            id: zeroPriceID,
            code: "ZERO",
            name: "Zero Price",
            currency: .usd,
            price: 0
        ))
        XCTAssertEqual(store.asset(id: zeroPriceID)?.price, 0)
        XCTAssertEqual(store.asset(id: zeroPriceID)?.valueInVND(exchangeRateUSDToVND: 25_500), 0)

        XCTAssertThrowsError(
            try store.send(.createAsset(
                id: UUID(),
                code: "NEG",
                name: "Negative",
                currency: .usd,
                price: -1
            ))
        )
        XCTAssertThrowsError(
            try store.send(.createAsset(
                id: UUID(),
                code: "NAN",
                name: "NaN",
                currency: .usd,
                price: .nan
            ))
        )

        let fracID = UUID()
        try store.send(.createAsset(
            id: fracID,
            code: "FRAC",
            name: "Fractional",
            currency: .usd,
            price: 12.5
        ))
        try store.send(.setUnits(assetID: fracID, units: 2.5))
        // 12.5 * 2.5 * 25_500 = 796_875
        XCTAssertEqual(store.snapshot.totalValueInVND, 796_875)

        try store.send(.setUnits(assetID: fracID, units: 0))
        XCTAssertEqual(store.asset(id: fracID)?.units, 0)
        XCTAssertEqual(store.snapshot.totalValueInVND, 0)
        let savesAfterDrain = persistence.savedSnapshots.count

        try store.send(.setUnits(assetID: fracID, units: 0.1))
        XCTAssertEqual(store.asset(id: fracID)?.units, 0.1)
        XCTAssertEqual(persistence.savedSnapshots.count, savesAfterDrain + 1)
    }
}

private enum TestFailure: Error {
    case expected
}
