import Foundation

public enum FinancialCurrency: String, Codable, CaseIterable, Identifiable, Sendable {
    case usd = "USD"
    case vnd = "VND"

    public var id: String { rawValue }
}

public struct FinancialAsset: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public var code: String
    public var name: String
    public var currency: FinancialCurrency
    public var price: Double
    public var units: Double

    public init(
        id: UUID,
        code: String,
        name: String,
        currency: FinancialCurrency,
        price: Double,
        units: Double = 0
    ) {
        self.id = id
        self.code = code
        self.name = name
        self.currency = currency
        self.price = price
        self.units = units
    }

    public var nativeValue: Double {
        units * price
    }

    public func valueInVND(exchangeRateUSDToVND: Double) -> Double {
        switch currency {
        case .usd:
            nativeValue * exchangeRateUSDToVND
        case .vnd:
            nativeValue
        }
    }
}

public struct FinancialSnapshot: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 4
    public static let defaultExchangeRateUSDToVND = 25_500.0

    public var schemaVersion: Int
    public var exchangeRateUSDToVND: Double
    public var assets: [FinancialAsset]

    private enum CodingKeys: String, CodingKey {
        case schemaVersion, exchangeRateUSDToVND, assets
    }

    public init(
        schemaVersion: Int = Self.currentSchemaVersion,
        exchangeRateUSDToVND: Double = Self.defaultExchangeRateUSDToVND,
        assets: [FinancialAsset] = []
    ) {
        self.schemaVersion = schemaVersion
        self.exchangeRateUSDToVND = exchangeRateUSDToVND
        self.assets = assets
    }

    // Schema 3 and lower stored transaction history. Their units are the sum of
    // those transactions. Schema 4 stores `units` directly and requires it.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let storedVersion = try container.decode(Int.self, forKey: .schemaVersion)
        exchangeRateUSDToVND = try container.decode(Double.self, forKey: .exchangeRateUSDToVND)

        guard storedVersion <= Self.currentSchemaVersion else {
            // Keep the stored version so the store and persistence reject it as unsupported.
            schemaVersion = storedVersion
            assets = []
            return
        }

        if storedVersion < Self.currentSchemaVersion {
            assets = try container.decode([TransactionBasedAsset].self, forKey: .assets).map(\.asset)
        } else {
            assets = try container.decode([FinancialAsset].self, forKey: .assets)
        }
        schemaVersion = Self.currentSchemaVersion
    }

    public var totalValueInVND: Double {
        assets.reduce(0) {
            $0 + $1.valueInVND(exchangeRateUSDToVND: exchangeRateUSDToVND)
        }
    }
}

private struct TransactionBasedAsset: Decodable {
    let id: UUID
    let code: String
    let name: String
    let currency: FinancialCurrency
    let price: Double
    let transactions: [TransactionRecord]

    struct TransactionRecord: Decodable {
        let units: Double
    }

    var asset: FinancialAsset {
        let total = transactions.reduce(0) { $0 + $1.units }
        return FinancialAsset(
            id: id,
            code: code,
            name: name,
            currency: currency,
            price: price,
            units: total > 0 ? total : 0
        )
    }
}
