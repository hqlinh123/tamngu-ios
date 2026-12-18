import Foundation
import Observation
import PresentationKit

/// Premium chỉ bán bằng In-App Purchase (App Store Việt Nam)
@MainActor @Observable
public final class PremiumViewModel {
    public private(set) var plans: [PremiumPlan] = []
    public private(set) var benefits: [String] = []
    public private(set) var loading = true
    public var selected: String?
    public private(set) var purchasing = false
    public private(set) var message: String?

    private let getPlans: GetPremiumPlansUseCase
    private let getCatalog: GetPremiumCatalogUseCase
    private let purchase: PurchasePremiumUseCase
    public init(getPlans: GetPremiumPlansUseCase, getCatalog: GetPremiumCatalogUseCase, purchase: PurchasePremiumUseCase) {
        self.getPlans = getPlans; self.getCatalog = getCatalog; self.purchase = purchase
    }

    public func load() async {
        loading = true; defer { loading = false }
        benefits = await getCatalog.execute().benefits
        do {
            plans = try await getPlans.execute()
            if plans.isEmpty { message = "Chưa tải được gói từ App Store. Kiểm tra mạng rồi thử lại." }
        } catch {
            message = ErrorMessage.from(error)
        }
        selected = plans.first(where: \.isBestValue)?.id ?? plans.first?.id
    }

    public var selectedPlan: PremiumPlan? { plans.first { $0.id == selected } }

    /// Nút mua: có dùng thử thì nói rõ số ngày
    public var buttonTitle: String {
        guard let p = selectedPlan else { return "Chọn một gói" }
        return p.trialDays > 0 ? "Dùng thử miễn phí \(p.trialDays) ngày" : "Mua gói \(p.title.lowercased()) · \(p.displayPrice)"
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
