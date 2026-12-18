import Foundation
import Observation
import PresentationKit

/// Premium chỉ bán bằng In-App Purchase (App Store Việt Nam)
@MainActor @Observable
public final class PremiumViewModel {
    public private(set) var plans: [PremiumPlan] = []
    public var selected: String?
    public private(set) var purchasing = false
    public private(set) var message: String?

    private let getPlans: GetPremiumPlansUseCase
    private let purchase: PurchasePremiumUseCase
    public init(getPlans: GetPremiumPlansUseCase, purchase: PurchasePremiumUseCase) {
        self.getPlans = getPlans; self.purchase = purchase
    }

    public func load() async {
        plans = (try? await getPlans.execute()) ?? []
        selected = plans.first(where: \.isBestValue)?.id ?? plans.first?.id
    }

    /// true khi mua xong để View đóng màn
    public func buy() async -> Bool {
        guard let id = selected else { return false }
        purchasing = true; defer { purchasing = false }
        do {
            switch try await purchase.execute(planID: id) {
            case .success: return true
            case .pending: message = "Giao dịch đang chờ phê duyệt."; return false
            case .cancelled: return false
            }
        } catch {
            message = ErrorMessage.from(error)
            return false
        }
    }

    public func restore() async {
        do { try await purchase.restore(); message = "Đã khôi phục giao dịch." }
        catch { message = ErrorMessage.from(error) }
    }
}
