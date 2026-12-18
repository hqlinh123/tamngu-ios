import Foundation
import Observation
import Domain
import DataLayer
import MockData

/// Composition root: nơi duy nhất chọn hiện thực cụ thể (Data hay MockData) cho từng Repository/Service
/// rồi gói vào `UseCases`. Các module tính năng chỉ nhận ViewModel qua `useCases.make…ViewModel()`.
@MainActor @Observable
final class AppContainer {
    let useCases: UseCases
    var preferences: PreferencesRepository { useCases.preferences }

    init(useMockData: Bool = AppConfig.useMockData) {
        let mock = MockRepository()
        let api = APIClient(baseURL: AppConfig.apiBaseURL)

        // Có API thật cho repository nào thì đổi repository đó; phần còn lại vẫn dùng dữ liệu mẫu
        useCases = UseCases(
            auth: useMockData ? mock : RemoteAuthRepository(api: api, tokens: .shared),
            user: mock,
            learning: mock,
            vocabulary: useMockData ? mock : RemoteVocabularyRepository(api: api),
            content: mock,
            ai: mock,
            tutors: mock,
            billing: mock,
            preferences: UserDefaultsPreferencesRepository(),
            purchases: StoreKitPurchaseService(),
            reminders: LocalReminderScheduler(),
            speech: SystemSpeechService()
        )
    }
}
