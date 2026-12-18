import Foundation

public struct ReminderSetting: Identifiable, Hashable, Codable, Sendable {
    public enum Kind: String, Codable, Sendable { case mainStudy, dueReview, quickWords, streakGuard, lockScreenWord, quietHours }
    public var id: Kind { kind }
    public var kind: Kind
    public var isOn: Bool
    public var hour: Int
    public var minute: Int
    public var weekdays: Set<Int>   // 2 = Thứ Hai … 1 = Chủ Nhật (theo Calendar)
    public init(kind: Kind, isOn: Bool, hour: Int, minute: Int, weekdays: Set<Int> = Set(2...6)) {
        self.kind = kind; self.isOn = isOn; self.hour = hour; self.minute = minute; self.weekdays = weekdays
    }
}

extension ReminderSetting {
    /// Cài đặt nhắc học mặc định cho người dùng mới
    public static let defaults: [ReminderSetting] = [
        .init(kind: .mainStudy, isOn: true, hour: 20, minute: 0),
        .init(kind: .dueReview, isOn: true, hour: 19, minute: 0, weekdays: Set(1...7)),
        .init(kind: .quickWords, isOn: true, hour: 8, minute: 0, weekdays: Set(1...7)),
        .init(kind: .streakGuard, isOn: true, hour: 22, minute: 0, weekdays: Set(1...7)),
        .init(kind: .lockScreenWord, isOn: false, hour: 9, minute: 0, weekdays: Set(1...7)),
        .init(kind: .quietHours, isOn: true, hour: 23, minute: 0, weekdays: Set(1...7)),
    ]
}
