import SwiftUI
import Observation

/// Điều hướng: mỗi tab có một NavigationStack riêng; luồng đăng nhập là stack toàn màn hình.
@MainActor @Observable
public final class Router {
    public var tab: TNTabSelection = .learn
    public var paths: [TNTabSelection: [Route]] = [:]
    public var sheet: SheetRoute?
    /// Luồng toàn màn hình (bắt đầu, đăng nhập) — nil khi đã vào app
    public var authFlow: [Route]? = nil

    public init() {}

    public func push(_ route: Route) {
        if route.tabRoot != nil, let root = route.tabRoot { tab = root; paths[root] = []; return }
        if authFlow != nil { authFlow?.append(route); return }
        paths[tab, default: []].append(route)
    }
    public func pop() {
        if var f = authFlow, !f.isEmpty { f.removeLast(); authFlow = f; return }
        if !(paths[tab] ?? []).isEmpty { paths[tab]?.removeLast() }
    }
    public func popToRoot() { paths[tab] = [] }
    public func present(_ sheet: SheetRoute) { self.sheet = sheet }
    /// Gọi khi vào app chính (để lưu trạng thái đã onboard)
    public var onEnterApp: (() -> Void)?

    /// Vào app chính sau khi đăng nhập / đăng ký xong
    public func enterApp() {
        authFlow = nil; tab = .learn
        onEnterApp?()
    }
    public func binding(for tab: TNTabSelection) -> Binding<[Route]> {
        Binding(get: { self.paths[tab] ?? [] }, set: { self.paths[tab] = $0 })
    }
}
