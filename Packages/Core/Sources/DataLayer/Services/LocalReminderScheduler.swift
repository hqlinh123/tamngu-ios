import Foundation
import Domain
import UserNotifications

// MARK: - Thông báo nhắc học

public struct LocalReminderScheduler: ReminderScheduler {
    public init() {}

    public func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])) ?? false
    }

    /// Đặt từng thông báo một lần, đúng giờ, với nội dung đã tính sẵn.
    /// Xoá mọi thông báo chờ cũ (kể cả loại lặp lại của bản trước) trừ lời nhắc "Nhắc sau 30 phút" người học vừa bấm.
    public func schedule(_ reminders: [PlannedReminder]) async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests().map(\.identifier).filter { !$0.hasPrefix("tn.snooze.") }
        center.removePendingNotificationRequests(withIdentifiers: pending)
        let cal = Calendar.current
        for r in reminders {
            let content = UNMutableNotificationContent()
            content.title = r.title; content.body = r.body
            content.sound = .default
            content.categoryIdentifier = r.kind.rawValue
            content.threadIdentifier = r.kind.rawValue
            let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: r.date)
            let req = UNNotificationRequest(identifier: r.id, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false))
            try? await center.add(req)
        }
        // Nút hành động trên thông báo "Đến giờ học"
        let study = UNNotificationCategory(identifier: ReminderSetting.Kind.mainStudy.rawValue,
            actions: [UNNotificationAction(identifier: "study-now", title: "Học ngay", options: .foreground),
                      UNNotificationAction(identifier: "snooze-30", title: "Nhắc sau 30 phút")],
            intentIdentifiers: [])
        center.setNotificationCategories([study])
    }
}
