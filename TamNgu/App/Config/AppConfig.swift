import Foundation

/// Cấu hình môi trường. Đổi `useMockData` sang false khi backend sẵn sàng.
enum AppConfig {
    /// Địa chỉ API. Khi phát triển có thể trỏ về backend trên máy: trong scheme đặt biến môi trường
    /// `TN_API_URL = http://localhost:4000/v1` (Product ▸ Scheme ▸ Edit Scheme ▸ Run ▸ Arguments).
    static let apiBaseURL: URL = {
        #if DEBUG
        if let raw = ProcessInfo.processInfo.environment["TN_API_URL"], let url = URL(string: raw) { return url }
        #endif
        return URL(string: "https://api.tamngu.vn/v1")!
    }()
    /// true: toàn bộ dữ liệu mẫu (để chụp màn hình, demo). false: dữ liệu thật lưu trên máy
    static let useMockData = false
    static let appGroup = "group.vn.tamngu"
}
