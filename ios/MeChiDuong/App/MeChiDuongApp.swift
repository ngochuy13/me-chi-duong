import SwiftUI

@main
struct MeChiDuongApp: App {
    @State private var services = AppServices()
    @State private var router = AppRouter()

    var body: some Scene {
        WindowGroup {
            RootView(services: services)
                .environment(router)
        }
    }
}
