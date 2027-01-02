import FinanceCore
import Foundation

/// Composition root. Constructor injection only — no DI framework (ADR-10).
@MainActor
final class AppDependencyContainer {
    private let financeLoader: SuperAppModel.FinanceLoader

    init(
        financeLoader: @escaping SuperAppModel.FinanceLoader = { FinanceBootstrap.make() }
    ) {
        self.financeLoader = financeLoader
    }

    func makeFinanceState() -> FeatureBootstrapState<FinanceStore> {
        financeLoader()
    }

    func makeSuperAppModel(loadImmediately: Bool = true) -> SuperAppModel {
        SuperAppModel(
            financeLoader: financeLoader,
            loadImmediately: loadImmediately
        )
    }

    func makeFinanceTabCoordinator() -> FinanceTabCoordinator {
        FinanceTabCoordinator()
    }

    func makeAppCoordinator(
        model: SuperAppModel? = nil,
        financeCoordinator: FinanceTabCoordinator? = nil
    ) -> AppCoordinator {
        AppCoordinator(
            model: model ?? makeSuperAppModel(),
            financeCoordinator: financeCoordinator ?? makeFinanceTabCoordinator()
        )
    }
}
