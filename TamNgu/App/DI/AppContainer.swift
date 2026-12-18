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
    /// Đồng bộ với máy chủ (nil ở chế độ dữ liệu mẫu)
    private let remoteContent: RemoteContentSource?
    private let events: RemoteEventReporter?
    private let sync: ProgressSync?
    private let config: RemoteConfigService?

    init(useMockData: Bool = AppConfig.useMockData) {
        if useMockData {
            useCases = .mock
            remoteContent = nil; events = nil; sync = nil; config = nil
            return
        }
        let api = APIClient(baseURL: AppConfig.apiBaseURL, tokens: TokenStore.shared)
        // Nội dung khoá học: bản trang quản trị xuất bản (tải về, lưu máy); bản đóng gói trong app chỉ là dự phòng khi chưa tải được lần nào
        let content = RemoteContentSource(baseURL: AppConfig.apiBaseURL, fallback: BundledContentSource())
        let events = RemoteEventReporter(baseURL: AppConfig.apiBaseURL, deviceID: RemoteEventReporter.deviceID())
        // Tiến độ lưu trên máy để học offline, tự đồng bộ lên tài khoản khi đã đăng nhập
        let file = FileProgressStore()
        let sync = ProgressSync(api: api, store: file)
        let store = SyncingProgressStore(inner: file, sync: sync)
        let config = RemoteConfigService(api: api)
        remoteContent = content; self.events = events; self.sync = sync; self.config = config

        let local = LocalRepository(content: content, store: store, events: events,
                                    reminderConfig: { await config.current.reminderConfig })
        let verifier = ApplePurchaseVerifier(api: api, store: store)
        let billing = RemoteBillingRepository(api: api)

        useCases = UseCases(
            auth: RemoteAuthRepository(api: api, store: store, sync: sync, profile: { try await local.profile() }),
            user: AccountUserRepository(local: local, api: api),
            learning: local,
            vocabulary: local,
            content: local,
            ai: RemoteAIRepository(api: api),
            tutors: RemoteTutorRepository(api: api),
            billing: billing,
            preferences: UserDefaultsPreferencesRepository(),
            purchases: StoreKitPurchaseService(catalog: { await billing.catalog() }, knownIDs: { billing.cachedCatalog().plans.map(\.id) },
                                               onVerified: { try await verifier.submit(signedTransaction: $0) }),
            reminders: LocalReminderScheduler(),
            speech: SystemSpeechService(),
            recognizer: SystemSpeechRecognizer(),
            handwriting: VisionHandwritingRecognizer(),
            reminderData: local
        )
    }

    /// Gọi khi app mở: kiểm tra nội dung mới trên máy chủ, ghi nhận lượt mở app
    func appDidOpen() {
        guard let remoteContent, let events, let sync, let config else { return }
        let reminders = useCases.updateReminders
        Task.detached(priority: .utility) {
            async let contentDone: Bool = remoteContent.refresh()
            async let configDone = config.refresh()
            _ = try? await sync.syncNow()
            _ = await (contentDone, configDone)
            // Sau khi đồng bộ (cài đặt có thể đổi ở máy khác) và có cấu hình mới: đặt lại lịch nhắc
            await reminders.refresh()
            await events.track(.appOpen)
            await events.flush()
        }
    }

    /// Gọi khi app vào nền: gửi các sự kiện còn chờ
    func appDidEnterBackground() {
        guard let events, let sync else { return }
        let reminders = useCases.updateReminders
        Task.detached(priority: .utility) {
            // Học xong hôm nay → bỏ nhắc "giữ chuỗi", cập nhật số phút còn lại, bài tiếp theo, số thẻ đến hạn
            await reminders.refresh()
            _ = try? await sync.syncNow()
            await events.flush()
        }
    }
}
