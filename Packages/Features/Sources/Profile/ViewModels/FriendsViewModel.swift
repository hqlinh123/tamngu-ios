import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class FriendsViewModel {
    public enum Tab: String, CaseIterable { case league = "Giải đấu tuần", friends = "Bạn bè (8)" }
    public var tab: Tab = .league
    public private(set) var board: [LeaderboardEntry] = []

    private let getLeaderboard: GetLeaderboardUseCase
    public init(getLeaderboard: GetLeaderboardUseCase) { self.getLeaderboard = getLeaderboard }

    public func load() async { board = (try? await getLeaderboard.execute()) ?? board }
}
