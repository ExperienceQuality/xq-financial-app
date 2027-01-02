import FinanceCore
import XCTest
@testable import ios_xq_finance_app

@MainActor
final class SuperAppContractTests: XCTestCase {
    func testFinanceFailureRetryReloadsFinanceOnly() {
        var financeAttempts = 0
        let container = AppDependencyContainer(
            financeLoader: {
                financeAttempts += 1
                return .failed("Finance unavailable")
            }
        )
        let model = container.makeSuperAppModel()

        assertFailure(model.financeState, message: "Finance unavailable")

        model.retryFinance()

        XCTAssertEqual(financeAttempts, 2)
    }

    func testFinanceLoadsOnceAtLaunch() throws {
        var financeAttempts = 0
        let financeStore = try FinanceStore(persistence: InMemoryFinancePersistence())
        let container = AppDependencyContainer(
            financeLoader: {
                financeAttempts += 1
                return .loaded(financeStore)
            }
        )

        _ = container.makeSuperAppModel()

        XCTAssertEqual(financeAttempts, 1)
    }

    func testSuperAppAccessibilityIdentifiersAreUniqueAndStable() {
        let identifiers = [
            SuperAppAccessibility.financeTab,
            SuperAppAccessibility.financeFailure,
            SuperAppAccessibility.financeRetry
        ]

        XCTAssertEqual(Set(identifiers).count, identifiers.count)
        XCTAssertEqual(SuperAppAccessibility.financeTab, "super-app.tab.finance")
        XCTAssertEqual(SuperAppAccessibility.financeFailure, "super-app.finance.failure")
        XCTAssertEqual(SuperAppAccessibility.financeRetry, "super-app.finance.retry")
    }

    private func assertFailure<Value>(
        _ state: FeatureBootstrapState<Value>,
        message: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        guard case .failed(let actualMessage) = state else {
            return XCTFail("Expected failed state", file: file, line: line)
        }
        XCTAssertEqual(actualMessage, message, file: file, line: line)
    }
}
