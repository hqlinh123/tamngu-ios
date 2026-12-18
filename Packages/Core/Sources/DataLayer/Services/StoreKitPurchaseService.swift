import Foundation
import Domain
import StoreKit

// MARK: - StoreKit 2 (Premium bằng In-App Purchase)

/// Mua Premium qua App Store. Gói (tên, mô tả, nhãn, thứ tự) lấy từ trang quản trị, giá lấy từ App Store;
/// mỗi giao dịch đã xác minh được gửi lên máy chủ (`onVerified`) để gắn Premium vào tài khoản Tam Ngữ.
public final class StoreKitPurchaseService: PurchaseService, @unchecked Sendable {
    private let catalog: @Sendable () async -> PremiumCatalog
    /// Mã gói đã biết (không gọi mạng) — để kiểm tra quyền Premium nhanh
    private let knownIDs: @Sendable () -> [String]
    private let onVerified: @Sendable (String) async throws -> Void
    private var updates: Task<Void, Never>?

    public init(catalog: @escaping @Sendable () async -> PremiumCatalog = { .fallback },
                knownIDs: @escaping @Sendable () -> [String] = { PremiumCatalog.fallback.plans.map(\.id) },
                onVerified: @escaping @Sendable (String) async throws -> Void = { _ in }) {
        self.catalog = catalog; self.knownIDs = knownIDs; self.onVerified = onVerified
        // Gia hạn, mua trên thiết bị khác, Ask to Buy được duyệt…
        updates = Task.detached { [onVerified] in
            for await result in Transaction.updates {
                if case .verified(let tx) = result {
                    try? await onVerified(result.jwsRepresentation)
                    await tx.finish()
                }
            }
        }
    }
    deinit { updates?.cancel() }

    public func plans() async throws -> [PremiumPlan] {
        let infos = await catalog().plans
        let products = try await Product.products(for: infos.map(\.id))
        return Self.merge(infos, prices: Dictionary(uniqueKeysWithValues: products.map { ($0.id, $0.displayPrice) }))
    }

    /// Ghép cấu hình gói với giá App Store; gói App Store chưa có (chưa duyệt, sai Product ID) thì không hiện vì không mua được
    static func merge(_ infos: [PremiumPlanInfo], prices: [String: String]) -> [PremiumPlan] {
        infos.compactMap { i in
            guard let price = prices[i.id] else { return nil }
            return PremiumPlan(id: i.id, title: i.title, note: i.note, displayPrice: price, badge: i.badge, trialDays: i.trialDays, periodMonths: i.periodMonths)
        }
    }

    public func purchase(planID: String) async throws -> PurchaseOutcome {
        guard let product = try await Product.products(for: [planID]).first else { return .cancelled }
        switch try await product.purchase() {
        case .success(let verification):
            guard case .verified(let tx) = verification else { return .cancelled }
            // Gửi lên máy chủ trước khi finish; lỗi mạng thì Transaction.updates / restore sẽ gửi lại
            try? await onVerified(verification.jwsRepresentation)
            await tx.finish()
            return .success
        case .pending: return .pending
        default: return .cancelled
        }
    }

    public func restore() async throws {
        try await AppStore.sync()
        for await result in Transaction.currentEntitlements {
            if case .verified = result { try? await onVerified(result.jwsRepresentation) }
        }
    }

    public func hasActivePremium() async -> Bool {
        let ids = knownIDs()
        for await result in Transaction.currentEntitlements {
            if case .verified(let tx) = result, ids.contains(tx.productID), tx.revocationDate == nil { return true }
        }
        return false
    }
}
