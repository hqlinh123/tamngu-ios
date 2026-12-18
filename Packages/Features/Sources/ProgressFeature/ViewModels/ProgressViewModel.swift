import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class ProgressViewModel {
    public enum Range: String, CaseIterable { case week = "Tuần", month = "Tháng" }
    public let days = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"]
    /// Vị trí hôm nay trong tuần (0 = Thứ Hai)
    public let today: Int
    public var range: Range = .week
    public private(set) var minutes: [Int] = Array(repeating: 0, count: 7)
    public private(set) var languages: [LanguageProgress] = []
    public private(set) var user: UserProfile = .placeholder
    public var totalMinutes: Int { minutes.reduce(0, +) }

    private let getStats: GetLearningStatsUseCase
    private let getProfile: GetProfileUseCase

    public init(getStats: GetLearningStatsUseCase, getProfile: GetProfileUseCase, calendar: Calendar = .current) {
        self.getStats = getStats; self.getProfile = getProfile
        today = (calendar.component(.weekday, from: .now) + 5) % 7
    }

    public func load() async {
        if let stats = try? await getStats.execute() { minutes = stats.weeklyMinutes; languages = stats.languages }
        if let u = try? await getProfile.execute() { user = u }
    }
}
