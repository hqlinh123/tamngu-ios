import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class HomeViewModel {
    public var language: Language = .english
    public private(set) var user: UserProfile = .placeholder
    public private(set) var lesson: Lesson = .placeholder
    public private(set) var dueCount = 0
    public private(set) var weekMinutes: [Int] = Array(repeating: 0, count: 7)
    /// Giờ hiện tại — tách ra để test
    var now: () -> Date = { .now }
    public private(set) var state: ViewState = .idle
    public var isLoading: Bool { state == .idle || state.isLoading }

    public var goalProgress: Double { user.dailyGoalMinutes == 0 ? 0 : Double(user.todayMinutes) / Double(user.dailyGoalMinutes) }

    /// Lời chào theo giờ trong ngày
    public var greeting: String {
        let h = Calendar.current.component(.hour, from: now())
        let part = h < 11 ? "sáng" : h < 13 ? "trưa" : h < 18 ? "chiều" : "tối"
        let name = user.name.trimmingCharacters(in: .whitespaces)
        return name.isEmpty || name == "Bạn" ? "Chào buổi \(part)" : "Chào buổi \(part), \(name)"
    }

    /// Dòng dưới "Mục tiêu hôm nay": không bao giờ ra số âm
    public var goalText: String {
        let left = user.dailyGoalMinutes - user.todayMinutes
        let streak = user.streakDays
        if left <= 0 { return streak > 0 ? "Đã đạt mục tiêu · chuỗi \(streak) ngày" : "Đã đạt mục tiêu hôm nay" }
        if user.todayMinutes > 0 { return "Còn \(left) phút nữa là đạt mục tiêu" }
        return streak > 0 ? "Học hôm nay để giữ chuỗi \(streak) ngày · còn \(left) phút" : "Còn \(left) phút để đạt mục tiêu hôm nay"
    }

    public enum DayState { case done, today, missed, future }
    /// Trạng thái 7 ô T2…CN của tuần này
    public var weekStates: [DayState] {
        var cal = Calendar.current; cal.firstWeekday = 2
        let wd = cal.component(.weekday, from: now()) // 1 = CN … 7 = T7
        let todayIndex = (wd + 5) % 7                  // 0 = T2 … 6 = CN
        return (0..<7).map { i in
            let studied = (weekMinutes[safe: i] ?? 0) > 0
            if i == todayIndex { return studied ? .done : .today }
            if i > todayIndex { return .future }
            return studied ? .done : .missed
        }
    }

    public var todayIndex: Int { (Calendar.current.component(.weekday, from: now()) + 5) % 7 }

    private let getDashboard: GetHomeDashboardUseCase
    public init(getDashboard: GetHomeDashboardUseCase) { self.getDashboard = getDashboard }

    public func load() async {
        if state != .loaded { state = .loading }
        do {
            let data = try await getDashboard.execute(language: language)
            user = data.user; lesson = data.currentLesson; dueCount = data.dueReviewCount; weekMinutes = data.weekMinutes
            state = .loaded
        } catch {
            state = .failed(ErrorMessage.from(error))
        }
    }
}

private extension Array {
    subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
}
