import Foundation
import PresentationKit

/// Tạo ViewModel của module này từ UseCases. App và Preview đều gọi qua đây.
@MainActor
extension UseCases {
    public func makeHomeViewModel() -> HomeViewModel { .init(getDashboard: getHomeDashboard) }
    public func makeCourseMapViewModel() -> CourseMapViewModel { .init(getCourseMap: getCourseMap) }
    public func makeRemindersViewModel() -> RemindersViewModel { .init(settings: ReminderSetting.defaults, updateReminders: updateReminders) }
}
