import Foundation
import Domain
import StoreKit

// MARK: - StoreKit 2 (Premium bằng In-App Purchase)

public final class StoreKitPurchaseService: PurchaseService, @unchecked Sendable {
    /// Product ID tạo trong App Store Connect
    public static let productIDs = ["vn.tamngu.premium.yearly", "vn.tamngu.premium.monthly", "vn.tamngu.premium.family"]
    private var updates: Task<Void, Never>?

    public init() {
        // Lắng nghe giao dịch gia hạn / mua trên thiết bị khác
        updates = Task.detached {
            for await result in Transaction.updates {
                if case .verified(let tx) = result { await tx.finish() }
            }
        }
    }
    deinit { updates?.cancel() }

    public func plans() async throws -> [PremiumPlan] {
        let products = try await Product.products(for: Self.productIDs)
        return Self.productIDs.compactMap { id in
            guard let p = products.first(where: { $0.id == id }) else { return nil }
            switch id {
            case "vn.tamngu.premium.yearly": return PremiumPlan(id: id, title: "Theo năm", note: "Thanh toán 1 lần mỗi năm", displayPrice: p.displayPrice, isBestValue: true)
            case "vn.tamngu.premium.monthly": return PremiumPlan(id: id, title: "Theo tháng", note: "Huỷ bất cứ lúc nào", displayPrice: p.displayPrice)
            default: return PremiumPlan(id: id, title: "Gia đình", note: "Tối đa 6 người, mỗi người một tài khoản", displayPrice: p.displayPrice)
            }
        }
    }

    public func purchase(planID: String) async throws -> PurchaseOutcome {
        guard let product = try await Product.products(for: [planID]).first else { return .cancelled }
        switch try await product.purchase() {
        case .success(let verification):
            if case .verified(let tx) = verification {
                // TODO: gửi tx.originalID + jwsRepresentation lên server để gắn Premium vào tài khoản Tam Ngữ
                await tx.finish(); return .success
            }
            return .cancelled
        case .pending: return .pending
        default: return .cancelled
        }
    }

    public func restore() async throws { try await AppStore.sync() }

    public func hasActivePremium() async -> Bool {
        for await result in Transaction.currentEntitlements {
            if case .verified(let tx) = result, Self.productIDs.contains(tx.productID), tx.revocationDate == nil { return true }
        }
        return false
    }
}
