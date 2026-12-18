import Foundation
import Observation
import PresentationKit

/// Trò chơi tạo tự động mỗi ngày, cuộn để tạo thêm không giới hạn
@MainActor @Observable
public final class DailyGamesViewModel {
    public private(set) var games: [DailyGame] = []
    public private(set) var countdown = "13:32"
    public private(set) var isLoadingMore = false

    private let getDailyGames: GetDailyGamesUseCase
    public init(getDailyGames: GetDailyGamesUseCase) { self.getDailyGames = getDailyGames }

    public func load() async {
        games = (try? await getDailyGames.execute()) ?? []
        countdown = Self.timeUntilMidnight()
    }

    public func loadMore() async {
        guard !isLoadingMore else { return }
        isLoadingMore = true; defer { isLoadingMore = false }
        let more = (try? await getDailyGames.execute()) ?? []
        // Bộ mới có id riêng để ForEach không trùng
        games.append(contentsOf: more.map { DailyGame(id: UUID().uuidString, kind: $0.kind, title: $0.title, source: $0.source) })
    }

    private static func timeUntilMidnight(now: Date = .now) -> String {
        let cal = Calendar.current
        guard let midnight = cal.nextDate(after: now, matching: DateComponents(hour: 0, minute: 0), matchingPolicy: .nextTime) else { return "" }
        let c = cal.dateComponents([.hour, .minute], from: now, to: midnight)
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }
}
