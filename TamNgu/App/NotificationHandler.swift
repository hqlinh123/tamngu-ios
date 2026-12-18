import Foundation
import UserNotifications
import PresentationKit

/// Xử lý khi người học chạm vào thông báo nhắc học hoặc nút trên thông báo
@MainActor
final class NotificationHandler: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationHandler()
    weak var router: Router?

    func install(router: Router) {
        self.router = router
        UNUserNotificationCenter.current().delegate = self
    }

    // Đang mở app vẫn hiện thông báo dạng banner
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let content = response.notification.request.content
        let kind = ReminderSetting.Kind(rawValue: content.categoryIdentifier)
        switch response.actionIdentifier {
        case "snooze-30":
            // Đặt lại đúng thông báo này sau 30 phút
            let copy = UNMutableNotificationContent()
            copy.title = content.title; copy.body = content.body; copy.sound = .default
            copy.categoryIdentifier = content.categoryIdentifier
            let req = UNNotificationRequest(identifier: "tn.snooze.\(UUID().uuidString)", content: copy,
                                            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 30 * 60, repeats: false))
            try? await center.add(req)
        case "study-now", UNNotificationDefaultActionIdentifier:
            await open(kind)
        default:
            break
        }
    }

    private func open(_ kind: ReminderSetting.Kind?) {
        guard let router, router.authFlow == nil else { return }
        switch kind {
        case .mainStudy?, .streakGuard?: router.push(.lesson)
        case .dueReview?: router.push(.review)
        default: break // từ mới: mở app là đủ
        }
    }
}
