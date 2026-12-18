import Foundation

public struct ReminderSetting: Identifiable, Hashable, Codable, Sendable {
    public enum Kind: String, Codable, Sendable, CaseIterable { case mainStudy, dueReview, quickWords, streakGuard, lockScreenWord, quietHours }
    public var id: Kind { kind }
    public var kind: Kind
    public var isOn: Bool
    /// Giờ nhắc (Không làm phiền: giờ bắt đầu)
    public var hour: Int
    public var minute: Int
    public var weekdays: Set<Int>   // 2 = Thứ Hai … 1 = Chủ Nhật (theo Calendar)
    /// Không làm phiền: giờ kết thúc
    public var endHour: Int?
    public var endMinute: Int?
    /// Luyện từ nhanh: các giờ trong ngày, tính bằng phút từ 00:00
    public var times: [Int]?
    /// Ôn thẻ: chỉ nhắc khi có ít nhất chừng này thẻ đến hạn
    public var minDueCards: Int?
    /// Từ mới trên màn khoá: cách nhau bao nhiêu giờ
    public var everyHours: Int?

    public init(kind: Kind, isOn: Bool, hour: Int, minute: Int, weekdays: Set<Int> = Set(2...6),
                endHour: Int? = nil, endMinute: Int? = nil, times: [Int]? = nil, minDueCards: Int? = nil, everyHours: Int? = nil) {
        self.kind = kind; self.isOn = isOn; self.hour = hour; self.minute = minute; self.weekdays = weekdays
        self.endHour = endHour; self.endMinute = endMinute; self.times = times; self.minDueCards = minDueCards; self.everyHours = everyHours
    }

    /// "20:00"
    public static func clock(_ minutes: Int) -> String { String(format: "%02d:%02d", (minutes / 60) % 24, minutes % 60) }
    public var startMinutes: Int { hour * 60 + minute }
    public var endMinutes: Int { (endHour ?? 7) * 60 + (endMinute ?? 0) }
    public var quickTimes: [Int] { (times?.isEmpty == false ? times! : [480, 750, 1290]).sorted() }
}

extension ReminderSetting {
    /// Cài đặt nhắc học mặc định cho người dùng mới (trang quản trị có thể thay)
    public static let defaults: [ReminderSetting] = [
        .init(kind: .mainStudy, isOn: true, hour: 20, minute: 0),
        .init(kind: .dueReview, isOn: true, hour: 19, minute: 0, weekdays: Set(1...7), minDueCards: 10),
        .init(kind: .quickWords, isOn: true, hour: 8, minute: 0, weekdays: Set(1...7), times: [480, 750, 1290]),
        .init(kind: .streakGuard, isOn: true, hour: 22, minute: 0, weekdays: Set(1...7)),
        .init(kind: .lockScreenWord, isOn: false, hour: 9, minute: 0, weekdays: Set(1...7), everyHours: 2),
        .init(kind: .quietHours, isOn: true, hour: 23, minute: 0, weekdays: Set(1...7), endHour: 7, endMinute: 0),
    ]

    /// Bổ sung loại nhắc còn thiếu (bản lưu cũ) theo thứ tự chuẩn
    public static func normalized(_ list: [ReminderSetting], defaults: [ReminderSetting] = ReminderSetting.defaults) -> [ReminderSetting] {
        Kind.allCases.compactMap { k in list.first { $0.kind == k } ?? defaults.first { $0.kind == k } ?? ReminderSetting.defaults.first { $0.kind == k } }
    }
}

/// Mẫu câu thông báo. Biến: {phut} {bai} {the} {chuoi} {tu} {doc} {nghia} {tam_ngu}
public struct ReminderTemplate: Codable, Hashable, Sendable {
    public var title: String
    public var body: String
    public init(title: String, body: String) { self.title = title; self.body = body }

    public static let defaults: [String: ReminderTemplate] = [
        ReminderSetting.Kind.mainStudy.rawValue: .init(title: "Đến giờ học rồi!", body: "Còn {phut} phút cho mục tiêu hôm nay. Bài tiếp theo: {bai}."),
        ReminderSetting.Kind.dueReview.rawValue: .init(title: "{the} thẻ sắp quên", body: "Ôn vài phút bây giờ để nhớ lâu hơn."),
        ReminderSetting.Kind.quickWords.rawValue: .init(title: "Từ mới: {tu}", body: "{doc} · {nghia} · {tam_ngu}"),
        ReminderSetting.Kind.streakGuard.rawValue: .init(title: "Giữ chuỗi {chuoi} ngày nhé", body: "Hôm nay bạn chưa học. Chỉ cần 5 phút trước 24:00."),
        ReminderSetting.Kind.lockScreenWord.rawValue: .init(title: "{tu} · {nghia}", body: "{tam_ngu}"),
    ]
}

/// Cấu hình nhắc học từ trang quản trị
public struct ReminderConfig: Codable, Hashable, Sendable {
    public var templates: [String: ReminderTemplate]
    public var defaults: [ReminderSetting]
    public init(templates: [String: ReminderTemplate], defaults: [ReminderSetting]) { self.templates = templates; self.defaults = defaults }
    public static let standard = ReminderConfig(templates: ReminderTemplate.defaults, defaults: ReminderSetting.defaults)

    public func template(_ kind: ReminderSetting.Kind) -> ReminderTemplate {
        templates[kind.rawValue] ?? ReminderTemplate.defaults[kind.rawValue] ?? .init(title: "Tam Ngữ", body: "")
    }
}

/// Những gì cần biết để viết nội dung thông báo
public struct ReminderContext: Sendable {
    public var now: Date
    public var calendar: Calendar
    public var dailyGoalMinutes: Int
    public var minutesToday: Int
    public var streak: Int
    public var nextLessonTitle: String?
    /// Thời điểm đến hạn của từng thẻ ôn
    public var dueDates: [Date]
    /// Từ để giới thiệu (ưu tiên từ chưa học)
    public var words: [Word]
    public var language: Language
    public init(now: Date, calendar: Calendar, dailyGoalMinutes: Int, minutesToday: Int, streak: Int, nextLessonTitle: String?,
                dueDates: [Date], words: [Word], language: Language) {
        self.now = now; self.calendar = calendar; self.dailyGoalMinutes = dailyGoalMinutes; self.minutesToday = minutesToday
        self.streak = streak; self.nextLessonTitle = nextLessonTitle; self.dueDates = dueDates; self.words = words; self.language = language
    }
    public var studiedToday: Bool { minutesToday > 0 }
}

/// Một thông báo đã tính sẵn nội dung, đặt một lần vào giờ cụ thể
public struct PlannedReminder: Hashable, Sendable, Identifiable {
    public let id: String
    public let kind: ReminderSetting.Kind
    public let date: Date
    public let title: String
    public let body: String
    public init(id: String, kind: ReminderSetting.Kind, date: Date, title: String, body: String) {
        self.id = id; self.kind = kind; self.date = date; self.title = title; self.body = body
    }
}

/// Tính các thông báo cho vài ngày tới từ cài đặt + tình hình học thật.
/// iOS chỉ giữ tối đa 64 thông báo chờ, nên lập lịch ngắn hạn rồi làm mới mỗi lần mở / thoát app.
public enum ReminderPlanner {
    public static let placeholders = ["phut", "bai", "the", "chuoi", "tu", "doc", "nghia", "tam_ngu"]

    public static func plan(_ settings: [ReminderSetting], config: ReminderConfig, context ctx: ReminderContext,
                            days: Int = 4, limit: Int = 60) -> [PlannedReminder] {
        let cal = ctx.calendar
        let on = { (k: ReminderSetting.Kind) in settings.first { $0.kind == k && $0.isOn } }
        let quiet = on(.quietHours)
        let today = cal.startOfDay(for: ctx.now)
        var out: [PlannedReminder] = []
        var wordIndex = 0
        func nextWord() -> Word? {
            guard !ctx.words.isEmpty else { return nil }
            defer { wordIndex += 1 }
            return ctx.words[wordIndex % ctx.words.count]
        }
        func add(_ kind: ReminderSetting.Kind, _ day: Date, _ minutes: Int, _ values: [String: String]) {
            guard let date = cal.date(byAdding: .minute, value: minutes, to: day), date > ctx.now else { return }
            if let q = quiet, isQuiet(minutes, start: q.startMinutes, end: q.endMinutes) { return }
            let t = config.template(kind)
            let f = DateFormatter(); f.calendar = cal; f.timeZone = cal.timeZone; f.dateFormat = "yyyyMMddHHmm"
            out.append(PlannedReminder(id: "tn.\(kind.rawValue).\(f.string(from: date))", kind: kind, date: date,
                                       title: render(t.title, values), body: render(t.body, values)))
        }
        func wordValues(_ w: Word) -> [String: String] {
            let surface = w.surface(in: ctx.language)
            let reading = ctx.language == .english ? (w.ipa ?? "") : (w.reading(in: ctx.language) ?? "")
            let others = Language.allCases.filter { $0 != ctx.language }.map { w.surface(in: $0) }
            return ["tu": surface, "doc": reading.isEmpty ? surface : reading, "nghia": w.vietnamese, "tam_ngu": others.joined(separator: " · ")]
        }

        for d in 0..<days {
            guard let day = cal.date(byAdding: .day, value: d, to: today) else { continue }
            let weekday = cal.component(.weekday, from: day)
            let isToday = d == 0
            if let s = on(.mainStudy), s.weekdays.contains(weekday) {
                let left = isToday ? max(0, ctx.dailyGoalMinutes - ctx.minutesToday) : ctx.dailyGoalMinutes
                if left > 0 {
                    add(.mainStudy, day, s.startMinutes, ["phut": "\(left)", "bai": ctx.nextLessonTitle ?? "ôn lại từ đã học"])
                }
            }
            if let s = on(.dueReview), s.weekdays.contains(weekday), let at = cal.date(byAdding: .minute, value: s.startMinutes, to: day) {
                let due = ctx.dueDates.filter { $0 <= at }.count
                if due >= (s.minDueCards ?? 10) { add(.dueReview, day, s.startMinutes, ["the": "\(due)"]) }
            }
            if let s = on(.quickWords), s.weekdays.contains(weekday) {
                for m in s.quickTimes { if let w = nextWord() { add(.quickWords, day, m, wordValues(w)) } }
            }
            if let s = on(.streakGuard), s.weekdays.contains(weekday), !(isToday && ctx.studiedToday) {
                // Ngày mai trở đi: chuỗi còn giữ nếu hôm nay có học; ngày đó máy sẽ tự bỏ nhắc khi bạn học xong
                let streak = isToday ? ctx.streak : (ctx.studiedToday ? ctx.streak + d : 0)
                if streak > 0 { add(.streakGuard, day, s.startMinutes, ["chuoi": "\(streak)"]) }
            }
            if let s = on(.lockScreenWord), s.weekdays.contains(weekday) {
                let step = max(1, s.everyHours ?? 2) * 60
                var m = s.startMinutes
                while m <= 21 * 60 { if let w = nextWord() { add(.lockScreenWord, day, m, wordValues(w)) }; m += step }
            }
        }
        return Array(out.sorted { $0.date < $1.date }.prefix(limit))
    }

    /// Khoảng không làm phiền có thể qua nửa đêm (23:00 – 07:00)
    public static func isQuiet(_ minutes: Int, start: Int, end: Int) -> Bool {
        start == end ? false : (start < end ? (minutes >= start && minutes < end) : (minutes >= start || minutes < end))
    }

    public static func render(_ text: String, _ values: [String: String]) -> String {
        var s = text
        for (k, v) in values { s = s.replacingOccurrences(of: "{\(k)}", with: v) }
        // Biến không có giá trị thì bỏ, dọn dấu thừa
        for k in placeholders { s = s.replacingOccurrences(of: "{\(k)}", with: "") }
        return s.replacingOccurrences(of: " ·  · ", with: " · ").trimmingCharacters(in: CharacterSet(charactersIn: " ·"))
    }
}
