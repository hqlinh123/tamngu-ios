import Foundation

/// Cấu hình môi trường. Đổi `useMockData` sang false khi backend sẵn sàng.
enum AppConfig {
    static let apiBaseURL = URL(string: "https://api.tamngu.vn/v1")!
    static let useMockData = true
    static let appGroup = "group.vn.tamngu"
}
