import Foundation
import XCTest
@testable import FinanceCore

final class ProductionFinancePersistenceTests: XCTestCase {
    func testSaveLoadRoundTripInTemporaryDirectory() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let persistence = ProductionFinancePersistence(
            directory: directory,
            keychainService: FinanceStorage.uiTestNamespace.keychainService
        )
        let assetID = UUID()
        let snapshot = FinancialSnapshot(
            exchangeRateUSDToVND: 26_000,
            assets: [
                FinancialAsset(
                    id: assetID,
                    code: "USD",
                    name: "Dollar",
                    currency: .usd,
                    price: 10,
                    units: 3
                )
            ]
        )

        try persistence.save(snapshot)
        let loaded = try XCTUnwrap(persistence.load())

        XCTAssertEqual(loaded, snapshot)
        XCTAssertEqual(loaded.assets.first?.units, 3)
        XCTAssertTrue(FileManager.default.fileExists(atPath: persistence.primaryURL.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: persistence.recoveryURL.path))
    }

    func testSchemaV3SnapshotSumsTransactionsAndKeepsOtherFields() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let persistence = ProductionFinancePersistence(directory: directory, keychainService: "")
        try writeFile(schemaV3Snapshot(assets: dollarAssetV3), to: persistence.primaryURL, in: directory)

        let loaded = try XCTUnwrap(persistence.load())

        XCTAssertEqual(loaded.schemaVersion, 4)
        XCTAssertEqual(loaded.exchangeRateUSDToVND, 26_000)
        XCTAssertEqual(loaded.assets.count, 1)
        let asset = try XCTUnwrap(loaded.assets.first)
        XCTAssertEqual(asset.id.uuidString, dollarAssetID)
        XCTAssertEqual(asset.code, "USD")
        XCTAssertEqual(asset.name, "Dollar")
        XCTAssertEqual(asset.currency, .usd)
        XCTAssertEqual(asset.price, 10)
        // +10 and -3 in the transaction history.
        XCTAssertEqual(asset.units, 7)
    }

    func testSchemaV3ResidueBelowZeroClampsToZero() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let persistence = ProductionFinancePersistence(directory: directory, keychainService: "")
        // 0.3 - 0.1 - 0.2 is about -2.8e-17 in floating point.
        let residueAsset = """
        {
          "id": "EEEEEEEE-EEEE-EEEE-EEEE-EEEEEEEEEEEE",
          "code": "RES",
          "name": "Residue",
          "currency": "USD",
          "price": 1,
          "transactions": [
            {"id": "11111111-1111-1111-1111-111111111111", "occurredAt": "2026-09-26T00:00:00Z", "units": 0.3},
            {"id": "22222222-2222-2222-2222-222222222222", "occurredAt": "2026-09-27T00:00:00Z", "units": -0.1},
            {"id": "33333333-3333-3333-3333-333333333333", "occurredAt": "2026-09-28T00:00:00Z", "units": -0.2}
          ]
        }
        """
        try writeFile(schemaV3Snapshot(assets: residueAsset), to: persistence.primaryURL, in: directory)

        let loaded = try XCTUnwrap(persistence.load())

        let units = try XCTUnwrap(loaded.assets.first?.units)
        XCTAssertEqual(units, 0)
        XCTAssertGreaterThanOrEqual(units, 0)
    }

    func testMigratingLoadRewritesPrimaryAndRecoveryWithoutTransactions() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let persistence = ProductionFinancePersistence(directory: directory, keychainService: "")
        let v3 = schemaV3Snapshot(assets: dollarAssetV3)
        try writeFile(v3, to: persistence.primaryURL, in: directory)
        try writeFile(v3, to: persistence.recoveryURL, in: directory)

        _ = try XCTUnwrap(persistence.load())

        for url in [persistence.primaryURL, persistence.recoveryURL] {
            let data = try Data(contentsOf: url)
            XCTAssertNil(
                String(decoding: data, as: UTF8.self).range(of: "transactions"),
                "\(url.lastPathComponent) still contains a transactions key"
            )
            let json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
            XCTAssertEqual((json["schemaVersion"] as? NSNumber)?.intValue, 4)
            let assets = try XCTUnwrap(json["assets"] as? [[String: Any]])
            XCTAssertEqual(assets.count, 1)
            XCTAssertNil(assets[0]["transactions"])
            XCTAssertEqual((assets[0]["units"] as? NSNumber)?.doubleValue, 7)
        }
    }

    func testRecoveryFileMigratesWhenPrimaryIsCorrupt() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let persistence = ProductionFinancePersistence(directory: directory, keychainService: "")
        try writeFile(Data("not-json".utf8), to: persistence.primaryURL, in: directory)
        try writeFile(schemaV3Snapshot(assets: dollarAssetV3), to: persistence.recoveryURL, in: directory)

        let loaded = try XCTUnwrap(persistence.load())

        XCTAssertEqual(loaded.schemaVersion, 4)
        XCTAssertEqual(loaded.assets.first?.code, "USD")
        XCTAssertEqual(loaded.assets.first?.units, 7)
    }

    func testCorruptPrimaryFallsBackToRecovery() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let persistence = ProductionFinancePersistence(
            directory: directory,
            keychainService: ""
        )
        let snapshot = FinancialSnapshot(exchangeRateUSDToVND: 25_500)
        try persistence.save(snapshot)
        try Data("not-json".utf8).write(to: persistence.primaryURL, options: .atomic)

        let loaded = try XCTUnwrap(persistence.load())
        XCTAssertEqual(loaded.exchangeRateUSDToVND, 25_500)
        XCTAssertTrue(FileManager.default.fileExists(atPath: persistence.primaryURL.path))
    }

    func testSchema4AssetWithoutUnitsFailsToDecode() throws {
        let missingUnits = Data(
            """
            {
              "schemaVersion": 4,
              "exchangeRateUSDToVND": 25500,
              "assets": [{
                "id": "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA",
                "code": "USD",
                "name": "Dollar",
                "currency": "USD",
                "price": 10
              }]
            }
            """.utf8
        )

        XCTAssertThrowsError(try JSONDecoder().decode(FinancialSnapshot.self, from: missingUnits))

        let withUnits = Data(
            """
            {
              "schemaVersion": 4,
              "exchangeRateUSDToVND": 25500,
              "assets": [{
                "id": "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA",
                "code": "USD",
                "name": "Dollar",
                "currency": "USD",
                "price": 10,
                "units": 5
              }]
            }
            """.utf8
        )
        let decoded = try JSONDecoder().decode(FinancialSnapshot.self, from: withUnits)
        XCTAssertEqual(decoded.assets.first?.units, 5)
    }

    func testUnsupportedSchemaVersionIsNotOverwritten() throws {
        let directory = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let persistence = ProductionFinancePersistence(
            directory: directory,
            keychainService: ""
        )
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let future = Data(
            """
            {"schemaVersion":999,"exchangeRateUSDToVND":25500,"assets":[]}
            """.utf8
        )
        try future.write(to: persistence.primaryURL, options: .atomic)
        let before = try Data(contentsOf: persistence.primaryURL)

        XCTAssertThrowsError(try persistence.load()) { error in
            XCTAssertEqual(error as? FinancePersistenceError, .unsupportedSchemaVersion(999))
        }
        XCTAssertEqual(try Data(contentsOf: persistence.primaryURL), before)
    }

    func testSaveFailureRollsBackPrimaryAndRecovery() throws {
        let directory = temporaryDirectory()
        defer {
            try? FileManager.default.setAttributes(
                [.posixPermissions: 0o755],
                ofItemAtPath: directory.path
            )
            try? FileManager.default.removeItem(at: directory)
        }
        let persistence = ProductionFinancePersistence(
            directory: directory,
            keychainService: ""
        )
        let original = FinancialSnapshot(exchangeRateUSDToVND: 25_500)
        try persistence.save(original)
        let originalPrimary = try Data(contentsOf: persistence.primaryURL)
        let originalRecovery = try Data(contentsOf: persistence.recoveryURL)

        try FileManager.default.setAttributes(
            [.posixPermissions: 0o555],
            ofItemAtPath: directory.path
        )

        let mutated = FinancialSnapshot(exchangeRateUSDToVND: 30_000)
        XCTAssertThrowsError(try persistence.save(mutated))

        try FileManager.default.setAttributes(
            [.posixPermissions: 0o755],
            ofItemAtPath: directory.path
        )
        XCTAssertEqual(try Data(contentsOf: persistence.primaryURL), originalPrimary)
        XCTAssertEqual(try Data(contentsOf: persistence.recoveryURL), originalRecovery)
    }

    func testUITestNamespaceUsesEmptyKeychainService() {
        XCTAssertEqual(FinanceStorage.uiTestNamespace.keychainService, "")
        XCTAssertEqual(FinanceStorage.uiTestNamespace.directoryName, "XQFinanceUITests")
    }

    private let dollarAssetID = "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA"

    /// Hand-written schema 3 asset: transactions +10 and -3, so units should be 7.
    private var dollarAssetV3: String {
        """
        {
          "id": "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA",
          "code": "USD",
          "name": "Dollar",
          "currency": "USD",
          "price": 10,
          "transactions": [
            {"id": "BBBBBBBB-BBBB-BBBB-BBBB-BBBBBBBBBBBB", "occurredAt": "2026-09-26T00:00:00Z", "units": 10},
            {"id": "CCCCCCCC-CCCC-CCCC-CCCC-CCCCCCCCCCCC", "occurredAt": "2026-09-27T00:00:00Z", "units": -3}
          ]
        }
        """
    }

    private func schemaV3Snapshot(assets: String) -> Data {
        Data(
            """
            {
              "schemaVersion": 3,
              "exchangeRateUSDToVND": 26000,
              "assets": [\(assets)]
            }
            """.utf8
        )
    }

    private func writeFile(_ data: Data, to url: URL, in directory: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
    }

    private func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("finance-persistence-\(UUID().uuidString)", isDirectory: true)
    }
}
