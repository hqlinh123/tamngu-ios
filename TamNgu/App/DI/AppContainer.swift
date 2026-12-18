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

    init(useMockData: Bool = AppConfig.useMockData) {
        if useMockData {
            useCases = .mock
            return
        }
        // Giai đoạn 1: học, ôn tập, từ vựng, tiến độ, bài đọc, trò chơi chạy trên máy với dữ liệu thật
        let local = LocalRepository(content: BundledContentSource(), store: FileProgressStore())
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
}
