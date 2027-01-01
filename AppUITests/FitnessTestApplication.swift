import XCTest
import XQXCUITestSupport

private let fitnessTabEnabledLaunchArgument = "--xq-fitness-tab-enabled"

enum FitnessTestApplication {
    static let descriptor = ApplicationDescriptor(
        bundleIdentifier: "com.xq.finance.ios-xq-finance-app",
        launchConfiguration: LaunchConfiguration(
            arguments: ["--xq-ui-testing", fitnessTabEnabledLaunchArgument],
            resetArguments: ["--xq-fitness-ui-testing-reset"]
        )
    )
}

enum SuperAppTestApplication {
    static let descriptor = ApplicationDescriptor(
        bundleIdentifier: "com.xq.finance.ios-xq-finance-app",
        launchConfiguration: LaunchConfiguration(
            arguments: ["--xq-ui-testing"],
            resetArguments: [
                "--xq-ui-testing-reset",
                "--xq-fitness-ui-testing-reset"
            ]
        )
    )

    static let fitnessEnabledDescriptor = ApplicationDescriptor(
        bundleIdentifier: "com.xq.finance.ios-xq-finance-app",
        launchConfiguration: LaunchConfiguration(
            arguments: ["--xq-ui-testing", fitnessTabEnabledLaunchArgument],
            resetArguments: [
                "--xq-ui-testing-reset",
                "--xq-fitness-ui-testing-reset"
            ]
        )
    )
}

/// Fitness UI tests skip while the Fitness tab is hidden (FIT-HIDE-01), so they are
/// not run in CI. Set to true when the tab ships again, matching
/// `AppFeatureFlags.fitnessEnabledByDefault` in the app target.
let fitnessTabShipped = false

func skipUnlessFitnessTabShipped() throws {
    try XCTSkipUnless(fitnessTabShipped, "Fitness tab is hidden (FIT-HIDE-01)")
}

@MainActor
class FitnessUITestCase: BaseUITestCase {
    override class var applicationDescriptor: ApplicationDescriptor {
        FitnessTestApplication.descriptor
    }

    override func setUpWithError() throws {
        try skipUnlessFitnessTabShipped()
        try super.setUpWithError()
    }

    var fitnessApp: XCUIApplication {
        guard let application else {
            preconditionFailure("Fitness UI tests must launch through shared setUp")
        }
        return application
    }

    override func verifyInitialState(in application: XCUIApplication) {
        selectFitnessTab(in: application)
        RoutineListScreen(application: application).emptyState.requireExistence()
    }

    @discardableResult
    func relaunchPreservingTestData() -> XCUIApplication {
        let app = relaunchApplication(FitnessTestApplication.descriptor, reset: false)
        selectFitnessTab(in: app)
        return app
    }

    @discardableResult
    func resetToCleanState() -> XCUIApplication {
        let app = relaunchApplication(FitnessTestApplication.descriptor, reset: true)
        selectFitnessTab(in: app)
        RoutineListScreen(application: app).emptyState.requireExistence()
        return app
    }

    private func selectFitnessTab(in application: XCUIApplication) {
        application.descendants(matching: .any)["super-app.tab.fitness"].tapWhenHittable()
    }
}
