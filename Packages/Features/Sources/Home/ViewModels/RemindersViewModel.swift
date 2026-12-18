import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class RemindersViewModel {
    /// (nhãn, weekday theo Calendar: 2 = Thứ Hai … 1 = Chủ Nhật)
    public let days: [(String, Int)] = [("T2", 2), ("T3", 3), ("T4", 4), ("T5", 5), ("T6", 6), ("T7", 7), ("CN", 1)]
    public private(set) var settings: [ReminderSetting]

    private let updateReminders: UpdateRemindersUseCase
    public init(settings: [ReminderSetting], updateReminders: UpdateRemindersUseCase) {
        self.settings = settings
        self.updateReminders = updateReminders
    }

    public func isOn(_ kind: ReminderSetting.Kind) -> Bool { settings.first { $0.kind == kind }?.isOn ?? false }

    public func set(_ kind: ReminderSetting.Kind, isOn: Bool) {
        guard let i = settings.firstIndex(where: { $0.kind == kind }) else { return }
        settings[i].isOn = isOn
    }

    public func isStudyDay(_ weekday: Int) -> Bool {
        settings.first { $0.kind == .mainStudy }?.weekdays.contains(weekday) ?? false
    }

    public func toggleDay(_ weekday: Int) {
        guard let i = settings.firstIndex(where: { $0.kind == .mainStudy }) else { return }
        if settings[i].weekdays.contains(weekday) { settings[i].weekdays.remove(weekday) } else { settings[i].weekdays.insert(weekday) }
    }

    public func requestPermission() async { _ = await updateReminders.requestPermission() }
    public func apply() async { await updateReminders.execute(settings) }
}
