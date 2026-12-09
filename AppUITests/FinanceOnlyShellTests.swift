import XCTest
import XQXCUITestSupport

@MainActor
final class FinanceOnlyShellTests: FinanceUITestCase {
    private var financeTab: XCUIElement {
        financeApp.descendants(matching: .any)["super-app.tab.finance"]
    }

    private var fitnessTab: XCUIElement {
        financeApp.descendants(matching: .any)["super-app.tab.fitness"]
    }

    func testFitnessTabIsAbsentAndFinanceIsTheOnlyTab() {
        AssetModelPortfolioScreen(application: financeApp).emptyState.requireExistence()
        financeTab.requireExistence()
        XCTAssertTrue(financeTab.isSelected)
        XCTAssertFalse(fitnessTab.exists)
        XCTAssertFalse(financeApp.tabBars.buttons["Fitness"].exists)
        XCTAssertEqual(financeApp.tabBars.buttons.count, 1)
    }

    func testFitnessContentIsNotReachableAtLaunch() {
        AssetModelPortfolioScreen(application: financeApp).emptyState.requireExistence()
        XCTAssertFalse(
            financeApp.descendants(matching: .any)[FitnessAccessibility.emptyRoutineList].exists
        )
    }
}