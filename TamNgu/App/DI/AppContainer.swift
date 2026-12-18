import Foundation
import Observation
import Domain
import DataLayer
import MockData

/// Composition root: nơi duy nhất chọn hiện thực cụ thể cho từng Repository/Service rồi gói vào `UseCases`.
/// Các module tính năng chỉ nhận ViewModel qua `useCases.make…ViewModel()`.
@MainActor @Observable
final class AppContainer {
    let useCases: UseCases
    var preferences: PreferencesRepository { useCases.preferences }
    /// Đồng bộ với máy chủ CMS (nil ở chế độ dữ liệu mẫu)
    private let remoteContent: RemoteContentSource?
    private let events: RemoteEventReporter?

    init(useMockData: Bool = AppConfig.useMockData) {
        if useMockData {
            useCases = .mock
            remoteContent = nil; events = nil
            return
        }
        // Giai đoạn 1: học, ôn tập, từ vựng, tiến độ, bài đọc, trò chơi chạy trên máy với dữ liệu thật
        // Nội dung: bản do trang quản trị xuất bản (tải về, lưu máy), luôn có bản đóng gói trong app làm dự phòng
        let content = RemoteContentSource(baseURL: AppConfig.apiBaseURL, fallback: BundledContentSource())
        let events = RemoteEventReporter(baseURL: AppConfig.apiBaseURL, deviceID: RemoteEventReporter.deviceID())
        remoteContent = content; self.events = events
        let local = LocalRepository(content: content, store: FileProgressStore(), events: events)
        // Giai đoạn 2–3 (cần máy chủ): AI, giáo viên 1-1, lịch sử thanh toán — tạm dùng dữ liệu mẫu
        let pending = MockRepository()

        useCases = UseCases(
            auth: LocalAuthRepository(store: local.store, profile: { try await local.profile() }),
            user: local,
            learning: local,
            vocabulary: local,
            content: local,
            ai: pending,
            tutors: pending,
            billing: pending,
            preferences: UserDefaultsPreferencesRepository(),
            purchases: StoreKitPurchaseService(),
            reminders: LocalReminderScheduler(),
            speech: SystemSpeechService(),
            recognizer: SystemSpeechRecognizer()
        )
    }

    /// Gọi khi app mở: kiểm tra nội dung mới trên máy chủ, ghi nhận lượt mở app
    func appDidOpen() {
        guard let remoteContent, let events else { return }
        Task.detached(priority: .utility) {
            await remoteContent.refresh()
            await events.track(.appOpen)
            await events.flush()
        }
    }

    /// Gọi khi app vào nền: gửi các sự kiện còn chờ
    func appDidEnterBackground() {
        guard let events else { return }
        Task.detached(priority: .utility) { await events.flush() }
    }
}
