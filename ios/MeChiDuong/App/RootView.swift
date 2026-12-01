import SwiftUI

struct RootView: View {
    let services: AppServices
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var search: SearchModel

    init(services: AppServices) {
        self.services = services
        _search = State(initialValue: SearchModel(location: services.location))
    }

    var body: some View {
        content
            .animation(.smooth, value: router.screen.name)
            .task { services.start() }
            .onChange(of: scenePhase, initial: true) { services.scenePhaseChanged(scenePhase) }
    }

    @ViewBuilder
    private var content: some View {
        switch router.screen {
        case .search:
            SearchView(model: search) { router.screen = .preview($0) }
        case .preview(let destination):
            RoutePreviewView(
                destination: destination, services: services,
                onBack: { router.screen = .search },
                onStart: { router.screen = .navigate(destination, $0) }
            )
        case .navigate(let destination, let route):
            NavigateView(
                destination: destination, route: route, services: services,
                onExit: { router.screen = .search }
            )
        }
    }
}

private extension AppRouter.Screen {
    /// Khoá so sánh cho animation (enum có giá trị đi kèm không Equatable).
    var name: String {
        switch self {
        case .search: "search"
        case .preview: "preview"
        case .navigate: "navigate"
        }
    }
}
