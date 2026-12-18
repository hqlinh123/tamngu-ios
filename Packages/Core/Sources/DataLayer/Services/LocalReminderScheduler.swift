import Foundation
import Domain
import UserNotifications

// MARK: - Thông báo nhắc học

public struct LocalReminderScheduler: ReminderScheduler {
    public init() {}

    public func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])) ?? false
    }

    public func apply(_ settings: [ReminderSetting]) async {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        let quiet = settings.first { $0.kind == .quietHours && $0.isOn }
        for s in settings where s.isOn && s.kind != .quietHours {
            for (hour, minute) in times(for: s) {
                if let q = quiet, isQuiet(hour: hour, quietStart: q.hour) { continue }
                for weekday in s.weekdays {
                    var date = DateComponents(); date.weekday = weekday; date.hour = hour; date.minute = minute
                    let content = UNMutableNotificationContent()
                    (content.title, content.body) = text(for: s.kind)
                    content.sound = .default
                    content.categoryIdentifier = s.kind.rawValue
                    let req = UNNotificationRequest(identifier: "\(s.kind.rawValue)-\(weekday)-\(hour)\(minute)",
                                                    content: content,
                                                    trigger: UNCalendarNotificationTrigger(dateMatching: date, repeats: true))
                    try? await center.add(req)
                }
            }
        }
        // Nút hành động trên thông báo "Đến giờ học"
        let study = UNNotificationCategory(identifier: ReminderSetting.Kind.mainStudy.rawValue,
            actions: [UNNotificationAction(identifier: "study-now", title: "Học ngay", options: .foreground),
                      UNNotificationAction(identifier: "snooze-30", title: "Nhắc sau 30 phút")],
            intentIdentifiers: [])
        center.setNotificationCategories([study])
    }

    private func times(for s: ReminderSetting) -> [(Int, Int)] {
        s.kind == .quickWords ? [(8, 0), (12, 30), (21, 30)] : [(s.hour, s.minute)]
    }
    private func isQuiet(hour: Int, quietStart: Int) -> Bool { hour >= quietStart || hour < 7 }
    private func text(for kind: ReminderSetting.Kind) -> (String, String) {
        switch kind {
        case .mainStudy: return ("Đến giờ học rồi!", "Còn 20 phút cho mục tiêu hôm nay. Bài tiếp theo đang chờ bạn.")
        case .dueReview: return ("Thẻ sắp quên", "Ôn 6 phút bây giờ để nhớ lâu hơn.")
        case .quickWords: return ("Từ mới hôm nay", "駅 (えき) · nhà ga · station · 车站")
        case .streakGuard: return ("Giữ chuỗi ngày nhé", "Học 5 phút trước 24:00 để không mất chuỗi.")
        case .lockScreenWord: return ("Từ mới", "Chạm để nghe cách đọc")
        case .quietHours: return ("", "")
        }
    }
}
