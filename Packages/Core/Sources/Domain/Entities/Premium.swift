import Foundation

/// Gói Premium bán qua In-App Purchase (App Store Việt Nam: chỉ IAP trong app).
/// Tên, mô tả, nhãn, thứ tự do trang quản trị cấu hình; giá lấy từ App Store.
public struct PremiumPlan: Identifiable, Hashable, Sendable {
    public let id: String          // product id trong App Store Connect
    public var title: String
    public var note: String
    public var displayPrice: String
    /// Nhãn nổi bật, ví dụ "Tiết kiệm nhất"
    public var badge: String?
    /// Số ngày dùng thử miễn phí (0 = không có)
    public var trialDays: Int
    /// Số tháng mỗi kỳ; nil = mua một lần
    public var periodMonths: Int?
    public var isBestValue: Bool { badge != nil }
    public init(id: String, title: String, note: String, displayPrice: String, badge: String? = nil, trialDays: Int = 0, periodMonths: Int? = nil) {
        self.id = id; self.title = title; self.note = note; self.displayPrice = displayPrice
        self.badge = badge; self.trialDays = trialDays; self.periodMonths = periodMonths
    }
}

/// Cấu hình một gói từ trang quản trị (chưa có giá)
public struct PremiumPlanInfo: Codable, Hashable, Sendable, Identifiable {
    public let id: String
    public var title: String
    public var note: String
    public var badge: String?
    public var periodMonths: Int?
    public var trialDays: Int
    /// Giá tham khảo (đồng) — chỉ dùng khi App Store chưa trả giá
    public var referencePriceVnd: Int
    public init(id: String, title: String, note: String, badge: String?, periodMonths: Int?, trialDays: Int, referencePriceVnd: Int) {
        self.id = id; self.title = title; self.note = note; self.badge = badge; self.periodMonths = periodMonths
        self.trialDays = trialDays; self.referencePriceVnd = referencePriceVnd
    }
}

/// Các gói đang bán và quyền lợi Premium
public struct PremiumCatalog: Codable, Hashable, Sendable {
    public var plans: [PremiumPlanInfo]
    public var benefits: [String]
    public init(plans: [PremiumPlanInfo], benefits: [String]) { self.plans = plans; self.benefits = benefits }

    /// Dùng khi chưa từng tải được cấu hình từ máy chủ
    public static let fallback = PremiumCatalog(plans: [
        PremiumPlanInfo(id: "vn.tamngu.premium.yearly", title: "Theo năm", note: "Thanh toán 1 lần mỗi năm", badge: "Tiết kiệm nhất", periodMonths: 12, trialDays: 7, referencePriceVnd: 0),
        PremiumPlanInfo(id: "vn.tamngu.premium.monthly", title: "Theo tháng", note: "Huỷ bất cứ lúc nào", badge: nil, periodMonths: 1, trialDays: 0, referencePriceVnd: 0),
        PremiumPlanInfo(id: "vn.tamngu.premium.family", title: "Gia đình", note: "Tối đa 6 người qua Chia sẻ trong gia đình", badge: nil, periodMonths: 12, trialDays: 0, referencePriceVnd: 0),
    ], benefits: ["Học không giới hạn cả 3 ngôn ngữ", "Gia sư AI và AI đóng vai không giới hạn", "Bộ từ vựng tự làm mới mỗi ngày", "Học offline, không quảng cáo"])
}

public enum PurchaseOutcome: Sendable { case success, pending, cancelled }
