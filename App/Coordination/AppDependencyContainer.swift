import FinanceCore
import FitnessCore
import Foundation

/// Composition root. Constructor injection only — no DI framework (ADR-10).
@MainActor
final class AppDependencyContainer {
    private let financeLoader: SuperAppModel.FinanceLoader
    private let fitnessLoader: SuperAppModel.FitnessLoader
    let featureFlags: AppFeatureFlags

    init(
        financeLoader: @escaping SuperAppModel.FinanceLoader = { FinanceBootstrap.make() },
        fitnessLoader: @escaping SuperAppModel.FitnessLoader = { FitnessBootstrap.make() },
        featureFlags: AppFeatureFlags = AppFeatureFlags.make(arguments: CommandLine.arguments)
    ) {
        self.financeLoader = financeLoader
        self.fitnessLoader = fitnessLoader
        self.featureFlags = featureFlags
    }

    func makeFinanceState() -> FeatureBootstrapState<FinanceStore> {
        financeLoader()
    }

    func makeFitnessState() -> FeatureBootstrapState<FitnessStore> {
        fitnessLoader()
    }

    func makeSuperAppModel(loadImmediately: Bool = true) -> SuperAppModel {
        SuperAppModel(
            financeLoader: financeLoader,
            fitnessLoader: fitnessLoader,
            loadsFitness: featureFlags.isFitnessEnabled,
            loadImmediately: loadImmediately
        )
    }

    func makeFinanceTabCoordinator() -> FinanceTabCoordinator {
        FinanceTabCoordinator()
    }

    func makeFitnessTabCoordinator() -> FitnessTabCoordinator {
        FitnessTabCoordinator()
    }

    func makeAppCoordinator(
        model: SuperAppModel? = nil,
        financeCoordinator: FinanceTabCoordinator? = nil,
        fitnessCoordinator: FitnessTabCoordinator? = nil
    ) -> AppCoordinator {
        AppCoordinator(
            model: model ?? makeSuperAppModel(),
            financeCoordinator: financeCoordinator ?? makeFinanceTabCoordinator(),
            fitnessCoordinator: fitnessCoordinator ?? makeFitnessTabCoordinator(),
            featureFlags: featureFlags
        )
    }
}
