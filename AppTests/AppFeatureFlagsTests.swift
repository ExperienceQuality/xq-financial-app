import XCTest
@testable import ios_xq_finance_app

final class AppFeatureFlagsTests: XCTestCase {
    func testFitnessHiddenByDefault() {
        XCTAssertFalse(AppFeatureFlags.make(arguments: []).isFitnessEnabled)
        XCTAssertFalse(AppFeatureFlags().isFitnessEnabled)
    }

    func testForceOnArgumentIgnoredWithoutUITestingFlag() {
        XCTAssertFalse(
            AppFeatureFlags.make(arguments: [AppFeatureFlags.fitnessTabArgument]).isFitnessEnabled
        )
    }

    func testForceOnArgumentHonouredWithUITestingFlag() {
        XCTAssertTrue(
            AppFeatureFlags.make(
                arguments: ["--xq-ui-testing", AppFeatureFlags.fitnessTabArgument]
            ).isFitnessEnabled
        )
    }

    func testUITestingAloneDoesNotEnableFitnessTab() {
        XCTAssertFalse(AppFeatureFlags.make(arguments: ["--xq-ui-testing"]).isFitnessEnabled)
    }

    func testFitnessImportFixtureDoesNotEnableFitnessTab() {
        let importArgs = ["--xq-fitness-import-fixture", "/tmp/x.json"]
        XCTAssertFalse(AppFeatureFlags.make(arguments: importArgs).isFitnessEnabled)
        XCTAssertFalse(
            AppFeatureFlags.make(arguments: ["--xq-ui-testing"] + importArgs).isFitnessEnabled
        )
    }

    func testFitnessBootstrapFailDoesNotEnableFitnessTab() {
        XCTAssertFalse(
            AppFeatureFlags.make(arguments: [FitnessBootstrap.bootstrapFailArgument]).isFitnessEnabled
        )
        XCTAssertFalse(
            AppFeatureFlags.make(
                arguments: ["--xq-ui-testing", FitnessBootstrap.bootstrapFailArgument]
            ).isFitnessEnabled
        )
    }

    func testFitnessTabArgumentConstant() {
        XCTAssertEqual(AppFeatureFlags.fitnessTabArgument, "--xq-fitness-tab-enabled")
        XCTAssertFalse(AppFeatureFlags.fitnessEnabledByDefault)
    }
}