import Foundation
import Observation
import PresentationKit

/// Nhắc nhở học: cài đặt lưu theo tài khoản (đồng bộ mọi máy), thông báo viết từ tình hình học thật
@MainActor @Observable
public final class RemindersViewModel {
    /// (nhãn, weekday theo Calendar: 2 = Thứ Hai … 1 = Chủ Nhật)
    public let days: [(String, Int)] = [("T2", 2), ("T3", 3), ("T4", 4), ("T5", 5), ("T6", 6), ("T7", 7), ("CN", 1)]
    public private(set) var settings: [ReminderSetting]
    public private(set) var loaded = false
    public private(set) var preview: PlannedReminder?
    /// nil = chưa hỏi; false = người dùng đã tắt thông báo trong Cài đặt iPhone
    public private(set) var notificationsAllowed: Bool?
    public private(set) var saving = false

    private let updateReminders: UpdateRemindersUseCase
    private var pendingSave: Task<Void, Never>?

    public init(updateReminders: UpdateRemindersUseCase) {
        self.updateReminders = updateReminders
        self.settings = ReminderSetting.defaults
    }

    public func load() async {
        settings = await updateReminders.load()
        loaded = true
        preview = await updateReminders.preview(settings)
        notificationsAllowed = await updateReminders.requestPermission()
    }

    func setting(_ kind: ReminderSetting.Kind) -> ReminderSetting? { settings.first { $0.kind == kind } }
    public func isOn(_ kind: ReminderSetting.Kind) -> Bool { setting(kind)?.isOn ?? false }

    private func change(_ kind: ReminderSetting.Kind, _ edit: (inout ReminderSetting) -> Void) {
        guard let i = settings.firstIndex(where: { $0.kind == kind }) else { return }
        edit(&settings[i])
        scheduleSave()
    }

    public func set(_ kind: ReminderSetting.Kind, isOn: Bool) { change(kind) { $0.isOn = isOn } }

    public func isStudyDay(_ weekday: Int) -> Bool { setting(.mainStudy)?.weekdays.contains(weekday) ?? false }
    public func toggleDay(_ weekday: Int) {
        change(.mainStudy) { s in if s.weekdays.contains(weekday) { s.weekdays.remove(weekday) } else { s.weekdays.insert(weekday) } }
    }

    // MARK: Giờ (Date chỉ dùng phần giờ:phút cho DatePicker)

    public func time(_ kind: ReminderSetting.Kind, end: Bool = false) -> Date {
        let s = setting(kind)
        let m = end ? (s?.endMinutes ?? 420) : (s?.startMinutes ?? 0)
        return Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: .now) ?? .now
    }

    public func setTime(_ kind: ReminderSetting.Kind, _ date: Date, end: Bool = false) {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        change(kind) { s in
            if end { s.endHour = c.hour; s.endMinute = c.minute } else { s.hour = c.hour ?? s.hour; s.minute = c.minute ?? s.minute }
        }
    }

    public func quickTime(_ index: Int) -> Date {
        let m = setting(.quickWords)?.quickTimes[safe: index] ?? 480
        return Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: .now) ?? .now
    }
    public func setQuickTime(_ index: Int, _ date: Date) {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        change(.quickWords) { s in
            var t = s.quickTimes
            guard t.indices.contains(index) else { return }
            t[index] = (c.hour ?? 0) * 60 + (c.minute ?? 0)
            s.times = t.sorted()
        }
    }

    public var minDueCards: Int { setting(.dueReview)?.minDueCards ?? 10 }
    public func setMinDueCards(_ n: Int) { change(.dueReview) { $0.minDueCards = min(100, max(1, n)) } }

    public var everyHours: Int { setting(.lockScreenWord)?.everyHours ?? 2 }
    public func setEveryHours(_ n: Int) { change(.lockScreenWord) { $0.everyHours = min(6, max(1, n)) } }

    // MARK: Mô tả từng dòng

    public func subtitle(_ kind: ReminderSetting.Kind) -> String {
        guard let s = setting(kind) else { return "" }
        let at = ReminderSetting.clock(s.startMinutes)
        switch kind {
        case .mainStudy:
            let n = s.weekdays.count
            return n == 7 ? "Mỗi ngày lúc \(at)" : n == 0 ? "Chưa chọn ngày nào" : "\(at), \(n) ngày mỗi tuần · bỏ qua nếu đã đủ mục tiêu"
        case .dueReview: return "\(at), khi có từ \(minDueCards) thẻ đến hạn"
        case .quickWords: return "\(s.quickTimes.count) lần/ngày · " + s.quickTimes.map(ReminderSetting.clock).joined(separator: " · ")
        case .streakGuard: return "\(at), chỉ khi hôm nay chưa học"
        case .lockScreenWord: return "Một từ mới mỗi \(everyHours) giờ, từ \(at) đến 21:00"
        case .quietHours: return "\(at) – \(ReminderSetting.clock(s.endMinutes))"
        }
    }

    /// Lưu sau 0,6 giây không đổi gì nữa (kéo giờ liên tục không lưu nhiều lần)
    private func scheduleSave() {
        pendingSave?.cancel()
        let snapshot = settings
        pendingSave = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(600))
            guard let self, !Task.isCancelled else { return }
            self.saving = true
            await self.updateReminders.execute(snapshot)
            self.preview = await self.updateReminders.preview(snapshot)
            self.saving = false
        }
    }

    /// Đợi lần lưu đang chờ (dùng trong test)
    public func flush() async { await pendingSave?.value }
}

extension Array {
    subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
}
