import Foundation
import PresentationKit

/// Tạo ViewModel của module này từ UseCases. App và Preview đều gọi qua đây.
@MainActor
extension UseCases {
    public func makeGameLibraryViewModel() -> GameLibraryViewModel { .init(getGames: getGames) }
    public func makeDailyGamesViewModel() -> DailyGamesViewModel { .init(getDailyGames: getDailyGames) }
    public func makeMatchGameViewModel() -> MatchGameViewModel { .init(words: getGameWords) }
    public func makeConnectGameViewModel() -> ConnectGameViewModel { .init(words: getGameWords, speak: speakText) }
    public func makeTrapGameViewModel() -> TrapGameViewModel { .init(words: getGameWords) }
    public func makeWordRainViewModel() -> WordRainViewModel { .init(words: getGameWords) }
}
