import Foundation
import PresentationKit

/// Tạo ViewModel của module này từ UseCases. App và Preview đều gọi qua đây.
@MainActor
extension UseCases {
    public func makeWrappedViewModel() -> WrappedViewModel { .init(getSummary: getYearSummary) }
    public func makeProfileViewModel() -> ProfileViewModel { .init(getProfile: getProfile) }
    public func makeSettingsViewModel() -> SettingsViewModel { .init(signOut: signOut) }
    public func makeBadgesViewModel() -> BadgesViewModel { .init(getBadges: getBadges) }
    public func makeFriendsViewModel() -> FriendsViewModel { .init(getLeaderboard: getLeaderboard) }
    public func makeOfflineViewModel() -> OfflineViewModel { .init(getInfo: getOfflineInfo) }
    public func makeMyPlanViewModel() -> MyPlanViewModel { .init(getProfile: getProfile, getCatalog: getPremiumCatalog, getHistory: getPaymentHistory, purchase: purchasePremium) }
    public func makeReferralViewModel() -> ReferralViewModel { .init(getProfile: getProfile) }
    public func makeShareCardViewModel() -> ShareCardViewModel { .init() }
}
