import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class HomeViewModel {
    public var language: Language = .english
    public private(set) var user: UserProfile = .placeholder
    public private(set) var lesson: Lesson = .placeholder
    public private(set) var dueCount = 0
    public private(set) var state: ViewState = .idle
    public var isLoading: Bool { state == .idle || state.isLoading }

    public var goalProgress: Double { user.dailyGoalMinutes == 0 ? 0 : Double(user.todayMinutes) / Double(user.dailyGoalMinutes) }

    private let getDashboard: GetHomeDashboardUseCase
    public init(getDashboard: GetHomeDashboardUseCase) { self.getDashboard = getDashboard }

    public func load() async {
        if state != .loaded { state = .loading }
        do {
            let data = try await getDashboard.execute(language: language)
            user = data.user; lesson = data.currentLesson; dueCount = data.dueReviewCount
            state = .loaded
        } catch {
            state = .failed(ErrorMessage.from(error))
        }
    }
}
