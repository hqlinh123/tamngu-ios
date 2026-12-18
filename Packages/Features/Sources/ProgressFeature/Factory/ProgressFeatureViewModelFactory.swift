import Foundation
import PresentationKit

/// Tạo ViewModel của module này từ UseCases. App và Preview đều gọi qua đây.
@MainActor
extension UseCases {
    public func makeProgressViewModel() -> ProgressViewModel { .init(getStats: getLearningStats, getProfile: getProfile) }
}
