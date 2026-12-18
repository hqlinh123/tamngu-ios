import Foundation

/// Cấu hình môi trường. Đổi `useMockData` sang false khi backend sẵn sàng.
enum AppConfig {
    static let apiBaseURL = URL(string: "https://api.tamngu.vn/v1")!
    /// true: toàn bộ dữ liệu mẫu (để chụp màn hình, demo). false: dữ liệu thật lưu trên máy
    static let useMockData = false
    static let appGroup = "group.vn.tamngu"
}
