import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class BadgesViewModel {
    public private(set) var badges: [Badge] = []
    public var unlockedCount: Int { badges.filter(\.unlocked).count }

    private let getBadges: GetBadgesUseCase
    public init(getBadges: GetBadgesUseCase) { self.getBadges = getBadges }

    public func load() async { badges = (try? await getBadges.execute()) ?? badges }
}
