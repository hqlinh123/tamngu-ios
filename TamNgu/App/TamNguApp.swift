import SwiftUI
import PresentationKit

@main
struct TamNguApp: App {
    @State private var router = Router()
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(TNAppearance.storageKey) private var appearance = TNAppearance.default
    private let container = AppContainer()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(router)
                .environment(container)
                .tint(TNColor.en)
                .preferredColorScheme(appearance.colorScheme)
                .onAppear(perform: start)
                .onOpenURL { url in DeepLink.handle(url, router: router) }
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active: container.appDidOpen()
            case .background: container.appDidEnterBackground()
            default: break
            }
        }
    }

    /// Lần đầu mở app → luồng bắt đầu; đã onboard → vào thẳng app chính
    private func start() {
        let preferences = container.preferences
        NotificationHandler.shared.install(router: router)
        router.onEnterApp = { preferences.setOnboarded(true) }
        if !preferences.hasOnboarded { router.authFlow = [] }
    }
}
