import Foundation
import PresentationKit

/// Tạo ViewModel của module này từ UseCases. App và Preview đều gọi qua đây.
@MainActor
extension UseCases {
    public func makePremiumViewModel() -> PremiumViewModel { .init(getPlans: getPremiumPlans, getCatalog: getPremiumCatalog, purchase: purchasePremium) }
    public func makeTutorsViewModel() -> TutorsViewModel { .init(getTutors: getTutors) }
    public func makeTutorBookingViewModel(id: String) -> TutorBookingViewModel {
        .init(tutorID: id, getTutors: getTutors, getSlots: getTutorSlots, book: bookTutorSession)
    }
}
