import Foundation
import Domain
import StoreKit

// MARK: - StoreKit 2 (Premium bằng In-App Purchase)

/// Mua Premium qua App Store. Danh sách mã gói lấy từ cấu hình trang quản trị (`premiumProducts`);
/// mỗi giao dịch đã xác minh được gửi lên máy chủ (`onVerified`) để gắn Premium vào tài khoản Tam Ngữ.
public final class StoreKitPurchaseService: PurchaseService, @unchecked Sendable {
    public static let defaultProductIDs = RemoteConfigDTO.defaults.premiumProducts
    private let productIDs: @Sendable () async -> [String]
    private let onVerified: @Sendable (String) async throws -> Void
    private var updates: Task<Void, Never>?

    public init(productIDs: @escaping @Sendable () async -> [String] = { StoreKitPurchaseService.defaultProductIDs },
                onVerified: @escaping @Sendable (String) async throws -> Void = { _ in }) {
        self.productIDs = productIDs; self.onVerified = onVerified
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
        let ids = await productIDs()
        let products = try await Product.products(for: ids)
        return ids.compactMap { id in
            guard let p = products.first(where: { $0.id == id }) else { return nil }
            if id.hasSuffix(".yearly") { return PremiumPlan(id: id, title: "Theo năm", note: "Thanh toán 1 lần mỗi năm", displayPrice: p.displayPrice, isBestValue: true) }
            if id.hasSuffix(".monthly") { return PremiumPlan(id: id, title: "Theo tháng", note: "Huỷ bất cứ lúc nào", displayPrice: p.displayPrice) }
            if id.hasSuffix(".family") { return PremiumPlan(id: id, title: "Gia đình", note: "Tối đa 6 người, mỗi người một tài khoản", displayPrice: p.displayPrice) }
            return PremiumPlan(id: id, title: p.displayName, note: p.description, displayPrice: p.displayPrice)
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
        let ids = await productIDs()
        for await result in Transaction.currentEntitlements {
            if case .verified(let tx) = result, ids.contains(tx.productID), tx.revocationDate == nil { return true }
        }
        return false
    }
}
