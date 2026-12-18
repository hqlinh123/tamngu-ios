import Foundation
import Observation
import PresentationKit

/// Gói & hoá đơn: gói đang dùng của tài khoản, khôi phục giao dịch, lịch sử thanh toán
@MainActor @Observable
public final class MyPlanViewModel {
    public private(set) var profile: UserProfile?
    public private(set) var catalog: PremiumCatalog?
    public private(set) var records: [PaymentRecord] = []
    public private(set) var loadingHistory = true
    public private(set) var restoring = false
    public private(set) var message: String?

    private let getProfile: GetProfileUseCase
    private let getCatalog: GetPremiumCatalogUseCase
    private let getHistory: GetPaymentHistoryUseCase
    private let purchase: PurchasePremiumUseCase
    public init(getProfile: GetProfileUseCase, getCatalog: GetPremiumCatalogUseCase, getHistory: GetPaymentHistoryUseCase, purchase: PurchasePremiumUseCase) {
        self.getProfile = getProfile; self.getCatalog = getCatalog; self.getHistory = getHistory; self.purchase = purchase
    }

    public func load() async {
        profile = try? await getProfile.execute()
        catalog = await getCatalog.execute()
        loadingHistory = true; defer { loadingHistory = false }
        do { records = try await getHistory.execute() } catch { message = ErrorMessage.from(error) }
    }

    public var isSignedIn: Bool { !(profile?.email.isEmpty ?? true) }
    public var isPremium: Bool { profile?.isPremium ?? false }

    /// "Premium · Theo năm" — tên gói lấy từ cấu hình trang quản trị
    public var planTitle: String {
        guard isPremium else { return "Gói miễn phí" }
        let name = profile?.premiumProductId.flatMap { id in catalog?.plans.first { $0.id == id }?.title }
        return name.map { "Premium · \($0)" } ?? "Premium"
    }

    public var planDetail: String {
        guard isPremium else { return "Học cơ bản, \(isSignedIn ? "giới hạn lượt AI mỗi ngày" : "chưa đăng nhập tài khoản")" }
        guard let until = profile?.premiumUntil else { return "Dùng không thời hạn" }
        if until.timeIntervalSinceNow > 50 * 365 * 86400 { return "Dùng không thời hạn" }
        let f = DateFormatter(); f.locale = Locale(identifier: "vi_VN"); f.dateFormat = "dd/MM/yyyy"
        return "Hiệu lực đến \(f.string(from: until))"
    }

    public func restore() async {
        restoring = true; defer { restoring = false }
        do {
            try await purchase.restore()
            await load()
            message = isPremium ? "Đã khôi phục gói Premium." : "Không tìm thấy gói Premium nào trên Apple ID này."
        } catch { message = ErrorMessage.from(error) }
    }
}
