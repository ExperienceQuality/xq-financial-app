import Foundation
import XCTest
@testable import FinanceCore

final class LegacyMigrationTests: XCTestCase {
    func testV2MigrationPreservesIdentityDateUnitsAndDiscardsPurchasePrice() throws {
        let assetID = "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA"
        let transactionID = "BBBBBBBB-BBBB-BBBB-BBBB-BBBBBBBBBBBB"
        let data = Data(
            """
            {
              "version": 2,
              "exchangeRateUSDToVND": 26000,
              "assets": [{
                "id": "\(assetID)",
                "symbol": "GOLD",
                "name": "Gold",
                "nativeCurrency": "VND",
                "currentPrice": 100000,
                "transactions": [{
                  "id": "\(transactionID)",
                  "date": "Sep 26, 2026",
                  "units": 2.5,
                  "unitPrice": 75000
                }]
              }]
            }
            """.utf8
        )

        let migrated = try LegacyPortfolioMigrator.migrate(data)

        XCTAssertEqual(migrated.schemaVersion, FinancialSnapshot.currentSchemaVersion)
        XCTAssertEqual(migrated.exchangeRateUSDToVND, 26_000)
        XCTAssertEqual(migrated.assets.first?.id.uuidString, assetID)
        XCTAssertEqual(migrated.assets.first?.code, "GOLD")
        XCTAssertEqual(migrated.assets.first?.currency, .vnd)
        XCTAssertEqual(migrated.assets.first?.units, 2.5)

        let encoded = String(decoding: try JSONEncoder().encode(migrated), as: UTF8.self)
        XCTAssertNil(encoded.range(of: "unitPrice"))
        XCTAssertNil(encoded.range(of: "transactions"))
    }

    func testV2MigrationSumsAllLegacyTransactionsIntoUnits() throws {
        let data = Data(
            """
            {
              "version": 2,
              "assets": [{
                "id": "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA",
                "symbol": "BTC",
                "name": "Bitcoin",
                "nativeCurrency": "USD",
                "currentPrice": 100,
                "transactions": [
                  {"id": "BBBBBBBB-BBBB-BBBB-BBBB-BBBBBBBBBBBB", "date": "Sep 26, 2026", "units": 2.5, "unitPrice": 10},
                  {"id": "CCCCCCCC-CCCC-CCCC-CCCC-CCCCCCCCCCCC", "date": "Sep 27, 2026", "units": 1.5, "unitPrice": 11}
                ]
              }, {
                "id": "DDDDDDDD-DDDD-DDDD-DDDD-DDDDDDDDDDDD",
                "symbol": "ETH",
                "name": "Ether",
                "nativeCurrency": "USD",
                "currentPrice": 50,
                "transactions": []
              }]
            }
            """.utf8
        )

        let migrated = try LegacyPortfolioMigrator.migrate(data)

        XCTAssertEqual(migrated.assets.count, 2)
        XCTAssertEqual(migrated.assets[0].units, 4)
        XCTAssertEqual(migrated.assets[1].units, 0)
        XCTAssertEqual(migrated.assets[1].code, "ETH")
    }

    func testV1DefaultsCurrencyAndExchangeRate() throws {
        let data = Data(
            """
            {
              "assets": [{
                "id": "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA",
                "symbol": "AAPL",
                "name": "Apple",
                "currentPrice": 100,
                "transactions": []
              }]
            }
            """.utf8
        )

        let migrated = try LegacyPortfolioMigrator.migrate(data)

        XCTAssertEqual(migrated.exchangeRateUSDToVND, 25_500)
        XCTAssertEqual(migrated.assets.first?.currency, .usd)
        XCTAssertEqual(migrated.assets.first?.units, 0)
    }

    func testInvalidLegacyDateFailsClosed() {
        let data = Data(
            """
            {
              "version": 2,
              "assets": [{
                "id": "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA",
                "symbol": "A",
                "name": "Asset",
                "nativeCurrency": "USD",
                "currentPrice": 1,
                "transactions": [{
                  "id": "BBBBBBBB-BBBB-BBBB-BBBB-BBBBBBBBBBBB",
                  "date": "not-a-date",
                  "units": 1,
                  "unitPrice": 1
                }]
              }]
            }
            """.utf8
        )

        XCTAssertThrowsError(try LegacyPortfolioMigrator.migrate(data))
    }
}
