import SwiftUI
import PresentationKit
import Onboarding

/// Gốc app: luồng bắt đầu/đăng nhập (toàn màn hình) hoặc app chính có tab bar.
struct RootView: View {
    @Environment(Router.self) private var router

    var body: some View {
        @Bindable var router = router
        Group {
            if let flow = router.authFlow {
                NavigationStack(path: Binding(get: { flow }, set: { router.authFlow = $0 })) {
                    WelcomeView().navigationDestination(for: Route.self) { RouteDestination(route: $0) }
                }
            } else {
                MainTabView()
            }
        }
        .sheet(item: $router.sheet) { sheet in SheetDestination(sheet: sheet) }
        .animation(.easeInOut(duration: 0.25), value: router.authFlow == nil)
    }
}

struct MainTabView: View {
    @Environment(Router.self) private var router

    var body: some View {
        @Bindable var router = router
        VStack(spacing: 0) {
            ZStack {
                ForEach(TNTabSelection.allCases, id: \.self) { tab in
                    NavigationStack(path: router.binding(for: tab)) {
                        RouteDestination(route: rootRoute(tab)).navigationDestination(for: Route.self) { RouteDestination(route: $0) }
                    }
                    .opacity(router.tab == tab ? 1 : 0)
                    .allowsHitTesting(router.tab == tab)
                }
            }
            // Ẩn tab bar khi đang ở màn con (bài học, trò chơi…) giống mockup
            if (router.paths[router.tab] ?? []).isEmpty {
                TNTabBar(selection: Binding(get: { TNTab(rawValue: router.tab.rawValue) ?? .learn },
                                            set: { router.tab = TNTabSelection(rawValue: $0.rawValue) ?? .learn }))
            }
        }
        .background(TNColor.background.ignoresSafeArea())
    }

    private func rootRoute(_ tab: TNTabSelection) -> Route {
        switch tab {
        case .learn: return .home
        case .vocab: return .vocabulary
        case .games: return .games
        case .discover: return .discover
        case .progress: return .progress
        }
    }
}
