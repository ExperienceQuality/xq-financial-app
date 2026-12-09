import Foundation
import Observation

/// App-level coordinator: tab selection + internal route hook. No URL scheme (D4).
@MainActor
@Observable
final class AppCoordinator {
    var selectedTab: SuperAppTab = .finance
    let model: SuperAppModel
    let financeCoordinator: FinanceTabCoordinator
    let fitnessCoordinator: FitnessTabCoordinator
    private let featureFlags: AppFeatureFlags

    var isFitnessTabVisible: Bool {
        featureFlags.isFitnessEnabled
    }

    init(
        model: SuperAppModel,
        financeCoordinator: FinanceTabCoordinator,
        fitnessCoordinator: FitnessTabCoordinator,
        featureFlags: AppFeatureFlags = AppFeatureFlags()
    ) {
        self.model = model
        self.financeCoordinator = financeCoordinator
        self.fitnessCoordinator = fitnessCoordinator
        self.featureFlags = featureFlags
    }

    func handle(_ route: AppRoute) {
        switch route {
        case .finance(let financeRoute):
            selectedTab = .finance
            financeCoordinator.handle(financeRoute)
        case .fitness(let fitnessRoute):
            guard featureFlags.isFitnessEnabled else {
                selectedTab = .finance
                return
            }
            selectedTab = .fitness
            fitnessCoordinator.handle(fitnessRoute)
        }
    }
}
