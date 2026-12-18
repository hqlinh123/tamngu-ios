import Foundation
import PresentationKit

/// Tạo ViewModel của module này từ UseCases. App và Preview đều gọi qua đây.
@MainActor
extension UseCases {
    public func makeGameLibraryViewModel() -> GameLibraryViewModel { .init(getGames: getGames) }
    public func makeDailyGamesViewModel() -> DailyGamesViewModel { .init(getDailyGames: getDailyGames) }
    public func makeMatchGameViewModel() -> MatchGameViewModel { .init() }
    public func makeConnectGameViewModel() -> ConnectGameViewModel { .init() }
    public func makeTrapGameViewModel() -> TrapGameViewModel { .init() }
    public func makeWordRainViewModel() -> WordRainViewModel { .init() }
}
