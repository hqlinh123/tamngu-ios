import Foundation
import PresentationKit

/// Tạo ViewModel của module này từ UseCases. App và Preview đều gọi qua đây.
@MainActor
extension UseCases {
    public func makeLanguagePickViewModel() -> LanguagePickViewModel { .init(preferences: learningPreferences) }
    public func makePlacementTestViewModel() -> PlacementTestViewModel { .init(test: placementTest) }
}
