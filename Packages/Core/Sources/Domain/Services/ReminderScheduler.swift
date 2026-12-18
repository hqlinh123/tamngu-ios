import Foundation

public protocol ReminderScheduler: Sendable {
    func requestPermission() async -> Bool
    func apply(_ settings: [ReminderSetting]) async
}
