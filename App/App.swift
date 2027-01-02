import FinanceCore
import Foundation
import Observation
import SwiftUI
import UIKit

@main
struct XQFinanceApp: App {
    @State private var appCoordinator = AppDependencyContainer().makeAppCoordinator()

    init() {
        #if DEBUG
        PersistenceSmokeTestRunner.runIfRequested()
        #endif
    }

    var body: some Scene {
        WindowGroup {
            SuperAppRootView(appCoordinator: appCoordinator)
        }
    }
}

enum SuperAppTab: Hashable {
    case finance
}

enum FeatureBootstrapState<Value> {
    case loading
    case loaded(Value)
    case failed(String)
}

@MainActor
@Observable
final class SuperAppModel {
    typealias FinanceLoader = () -> FeatureBootstrapState<FinanceStore>

    private(set) var financeState: FeatureBootstrapState<FinanceStore> = .loading

    private let financeLoader: FinanceLoader

    init(
        financeLoader: @escaping FinanceLoader = { FinanceBootstrap.make() },
        loadImmediately: Bool = true
    ) {
        self.financeLoader = financeLoader

        if loadImmediately {
            retryFinance()
        }
    }

    func retryFinance() {
        financeState = .loading
        financeState = financeLoader()
    }
}

struct SuperAppRootView: View {
    @Bindable var appCoordinator: AppCoordinator

    var body: some View {
        TabView(selection: $appCoordinator.selectedTab) {
            FinanceFeatureView(
                state: appCoordinator.model.financeState,
                retry: appCoordinator.model.retryFinance,
                coordinator: appCoordinator.financeCoordinator
            )
            .tabItem {
                Label("Finance", systemImage: "chart.pie.fill")
                    .accessibilityIdentifier(SuperAppAccessibility.financeTab)
            }
            .tag(SuperAppTab.finance)
        }
        .tint(XQPalette.accent)
        .background(TabBarAccessibilityBridge())
    }
}

private struct TabBarAccessibilityBridge: UIViewRepresentable {
    func makeUIView(context: Context) -> TabBarAccessibilityView {
        TabBarAccessibilityView()
    }

    func updateUIView(_ view: TabBarAccessibilityView, context: Context) {
        view.applyIdentifiers()
    }
}

private final class TabBarAccessibilityView: UIView {
    override func didMoveToWindow() {
        super.didMoveToWindow()
        DispatchQueue.main.async { [weak self] in
            self?.applyIdentifiers()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        applyIdentifiers()
    }

    func applyIdentifiers() {
        guard let tabBar = window?.firstDescendant(of: UITabBar.self),
              let items = tabBar.items,
              !items.isEmpty else {
            return
        }

        items[0].accessibilityIdentifier = SuperAppAccessibility.financeTab

        // SwiftUI's `.accessibilityIdentifier` on a `.tabItem` is applied to
        // the tab item model, but UIKit exposes the actual tappable tab as a
        // private `UITabBarButton` descendant. Set identifiers on those
        // controls as well so UI tests and assistive technologies see the
        // stable identity of the element users tap.
        for button in tabBar.descendants().compactMap({ $0 as? UIControl }) {
            if button.accessibilityLabel == "Finance" {
                button.accessibilityIdentifier = SuperAppAccessibility.financeTab
            }
        }
    }
}

private extension UIView {
    func descendants() -> [UIView] {
        subviews + subviews.flatMap { $0.descendants() }
    }

    func firstDescendant<View: UIView>(of type: View.Type) -> View? {
        if let match = self as? View {
            return match
        }

        for subview in subviews {
            if let match = subview.firstDescendant(of: type) {
                return match
            }
        }

        return nil
    }
}

private struct FinanceFeatureView: View {
    let state: FeatureBootstrapState<FinanceStore>
    let retry: () -> Void
    let coordinator: FinanceTabCoordinator

    var body: some View {
        switch state {
        case .loading:
            ProgressView("Loading Finance")
        case .loaded(let store):
            FinanceCoordinatorView(store: store, coordinator: coordinator)
        case .failed(let message):
            BootstrapFailureView(
                title: "Financial Data Unavailable",
                message: message,
                failureIdentifier: SuperAppAccessibility.financeFailure,
                retryIdentifier: SuperAppAccessibility.financeRetry,
                retry: retry
            )
        }
    }
}

private struct BootstrapFailureView: View {
    let title: String
    let message: String
    let failureIdentifier: String
    let retryIdentifier: String
    let retry: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            ContentUnavailableView {
                Label(title, systemImage: "externaldrive.badge.exclamationmark")
            } description: {
                Text(message)
            }

            Button("Retry", action: retry)
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier(retryIdentifier)
        }
        .padding()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(failureIdentifier)
    }
}

enum FinanceBootstrap {
    /// UI-test-only seam (D8 / CHAR-03). Never passed in production launches.
    static let bootstrapFailArgument = "--xq-finance-bootstrap-fail"

    static func make(
        arguments: [String] = CommandLine.arguments,
        fileManager: FileManager = .default
    ) -> FeatureBootstrapState<FinanceStore> {
        if arguments.contains(bootstrapFailArgument) {
            return .failed("Finance bootstrap forced failure for UI tests.")
        }
        do {
            guard let applicationSupport = fileManager.urls(
                for: .applicationSupportDirectory,
                in: .userDomainMask
            ).first else {
                return .failed("Application Support is unavailable on this device.")
            }
            let namespace = FinanceStorage.namespace(arguments: arguments)
            let directory = FinanceStorage.directory(
                baseURL: applicationSupport,
                namespace: namespace
            )
            try FinanceStorage.resetUITestDataIfRequested(
                directory: directory,
                namespace: namespace,
                arguments: arguments,
                fileManager: fileManager
            )
            let persistence = ProductionFinancePersistence(
                directory: directory,
                keychainService: namespace.keychainService,
                fileManager: fileManager
            )
            return .loaded(try FinanceStore(persistence: persistence))
        } catch {
            return .failed(error.bootstrapMessage)
        }
    }
}

private extension Error {
    var bootstrapMessage: String {
        (self as? LocalizedError)?.errorDescription ?? localizedDescription
    }
}
