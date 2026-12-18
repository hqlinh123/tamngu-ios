import Foundation

/// Tầng Domain chỉ khai báo "cần gì"; tầng Data hiện thực (API thật hoặc dữ liệu mẫu).
public protocol BillingRepository: Sendable {
    func history() async throws -> [PaymentRecord]
    /// Gói đang bán và quyền lợi Premium (trang quản trị cấu hình)
    func catalog() async -> PremiumCatalog
}
