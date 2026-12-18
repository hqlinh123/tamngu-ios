import Foundation
import Domain

/// Service giả lập cho Preview, test và khi chạy chưa có tài khoản App Store Connect
public struct MockPurchaseService: PurchaseService {
    public init() {}
    public func plans() async throws -> [PremiumPlan] {
        [PremiumPlan(id: "vn.tamngu.premium.yearly", title: "Theo năm", note: "Thanh toán 1 lần mỗi năm", displayPrice: "[GIÁ NĂM]", isBestValue: true),
         PremiumPlan(id: "vn.tamngu.premium.monthly", title: "Theo tháng", note: "Huỷ bất cứ lúc nào", displayPrice: "[GIÁ THÁNG]"),
         PremiumPlan(id: "vn.tamngu.premium.family", title: "Gia đình", note: "Tối đa 6 người, mỗi người một tài khoản", displayPrice: "[GIÁ GIA ĐÌNH]")]
    }
    public func purchase(planID: String) async throws -> PurchaseOutcome { .success }
    public func restore() async throws {}
    public func hasActivePremium() async -> Bool { false }
}
public struct MockReminderScheduler: ReminderScheduler {
    public init() {}
    public func requestPermission() async -> Bool { true }
    public func apply(_ settings: [ReminderSetting]) async {}
}
public struct MockSpeech: SpeechService {
    public init() {}
    public func speak(_ text: String, language: Language, rate: Float) async {}
}
