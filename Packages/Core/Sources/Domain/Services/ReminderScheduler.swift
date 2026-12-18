import Foundation

/// Đặt thông báo trên máy (iOS: UNUserNotificationCenter)
public protocol ReminderScheduler: Sendable {
    func requestPermission() async -> Bool
    /// Thay toàn bộ thông báo nhắc học đang chờ bằng danh sách mới
    func schedule(_ reminders: [PlannedReminder]) async
}

/// Nơi lưu cài đặt nhắc học và cung cấp tình hình học để viết nội dung thông báo
public protocol ReminderRepository: Sendable {
    func reminderSettings() async -> [ReminderSetting]
    func saveReminderSettings(_ settings: [ReminderSetting]) async throws
    func reminderContext() async -> ReminderContext
    func reminderConfig() async -> ReminderConfig
}

/// Lưu trong bộ nhớ — Preview / test
public actor InMemoryReminderRepository: ReminderRepository {
    var settings: [ReminderSetting]?
    let context: ReminderContext
    public init(context: ReminderContext = ReminderContext(now: .now, calendar: .current, dailyGoalMinutes: 20, minutesToday: 0, streak: 3,
                                                          nextLessonTitle: "Đặt phòng khách sạn", dueDates: [], words: [], language: .english)) {
        self.context = context
    }
    public func reminderSettings() async -> [ReminderSetting] { settings ?? ReminderSetting.defaults }
    public func saveReminderSettings(_ s: [ReminderSetting]) async throws { settings = s }
    public func reminderContext() async -> ReminderContext { context }
    public func reminderConfig() async -> ReminderConfig { .standard }
}
