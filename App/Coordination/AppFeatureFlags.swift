import Foundation

/// Production and UI-test configuration for optional app features.
struct AppFeatureFlags: Equatable, Sendable {
    static let fitnessEnabledByDefault = false
    static let fitnessTabArgument = "--xq-fitness-tab-enabled"

    private static let uiTestingArgument = "--xq-ui-testing"

    let isFitnessEnabled: Bool

    init(isFitnessEnabled: Bool = fitnessEnabledByDefault) {
        self.isFitnessEnabled = isFitnessEnabled
    }

    /// Resolves feature visibility from process launch arguments (unit-testable).
    static func make(arguments: [String]) -> AppFeatureFlags {
        let forceFitnessTabOn = arguments.contains(uiTestingArgument)
            && arguments.contains(fitnessTabArgument)
        return AppFeatureFlags(isFitnessEnabled: forceFitnessTabOn)
    }
}