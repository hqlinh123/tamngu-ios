import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class GameLibraryViewModel {
    public let filters = ["Tất cả", "Nghe", "Đọc", "Viết", "Tốc độ", "Đối kháng"]
    public var filter = "Tất cả"
    public private(set) var games: [GameInfo] = []
    public var filteredGames: [GameInfo] { games.filter { filter == "Tất cả" || $0.tag.contains(filter) } }

    private let getGames: GetGamesUseCase
    public init(getGames: GetGamesUseCase) { self.getGames = getGames }

    public func load() async { games = (try? await getGames.execute()) ?? games }
}
