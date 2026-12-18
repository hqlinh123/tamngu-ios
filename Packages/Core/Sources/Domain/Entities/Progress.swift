import Foundation

// MARK: - Tiến độ học lưu trên máy

/// Trạng thái ôn tập của một từ theo thuật toán SM-2.
public struct CardState: Codable, Hashable, Sendable {
    /// Hệ số dễ (SM-2), tối thiểu 1.3
    public var ease: Double
    /// Khoảng cách tới lần ôn sau, tính bằng giây
    public var interval: TimeInterval
    public var due: Date
    public var reps: Int
    public var lapses: Int

    public init(ease: Double = 2.5, interval: TimeInterval = 0, due: Date, reps: Int = 0, lapses: Int = 0) {
        self.ease = ease; self.interval = interval; self.due = due; self.reps = reps; self.lapses = lapses
    }

    /// Thẻ mới, đến hạn ngay
    public static func new(at date: Date) -> CardState { CardState(due: date) }

    /// Mức nhớ hiển thị trên giao diện
    public var mastery: Word.Mastery {
        if reps == 0 { return .new }
        return interval >= 21 * 86_400 ? .mastered : .learning
    }

    /// Chấm một lần ôn và tính lịch ôn tiếp theo
    public func reviewed(_ grade: ReviewGrade, at now: Date) -> CardState {
        var next = self
        switch grade {
        case .again:
            next.lapses += 1
            next.reps = 0
            next.ease = max(1.3, ease - 0.2)
            next.interval = 60
        case .hard:
            next.reps += 1
            next.ease = max(1.3, ease - 0.15)
            next.interval = max(6 * 60, interval * 1.2)
        case .good:
            next.reps += 1
            next.interval = reps == 0 ? 86_400 : (reps == 1 ? 3 * 86_400 : max(86_400, interval * ease))
        case .easy:
            next.reps += 1
            next.ease = ease + 0.15
            next.interval = reps == 0 ? 4 * 86_400 : max(4 * 86_400, interval * ease * 1.3)
        }
        next.due = now.addingTimeInterval(next.interval)
        return next
    }
}

/// Hoạt động trong một ngày (khoá là ngày theo lịch của máy, dạng yyyy-MM-dd)
public struct DayActivity: Codable, Hashable, Sendable {
    public var minutes: Int
    public var xp: Int
    public var lessons: Int
    public init(minutes: Int = 0, xp: Int = 0, lessons: Int = 0) { self.minutes = minutes; self.xp = xp; self.lessons = lessons }
}

/// Toàn bộ tiến độ của người học. Lưu thành một file JSON trên máy (xem ProgressStore).
public struct LearnerProgress: Codable, Hashable, Sendable {
    public var name: String
    public var email: String
    public var createdAt: Date
    public var dailyGoalMinutes: Int
    public var languages: [Language]
    public var totalXP: Int
    public var activity: [String: DayActivity]
    public var completedLessons: Set<String>
    /// Kết quả tốt nhất của mỗi bài (0…1)
    public var lessonAccuracy: [String: Double]
    public var cards: [String: CardState]
    public var savedWords: [String]
    public var isPremium: Bool
    /// Thông tin tài khoản lấy từ máy chủ (nil khi chưa đăng nhập)
    public var premiumUntil: Date?
    public var referralCode: String?
    public var premiumProductId: String?
    /// Số lần chọn sai từng cặp bẫy Nhật – Trung (sổ nhầm lẫn chéo)
    public var mixups: [String: Int]?
    /// Cài đặt nhắc học (đồng bộ theo tài khoản) và lúc sửa gần nhất — hai máy khác nhau thì lấy bản sửa sau
    public var reminders: [ReminderSetting]?
    public var remindersUpdatedAt: Date?

    public init(name: String = "Bạn", email: String = "", createdAt: Date = .now, dailyGoalMinutes: Int = 20,
                languages: [Language] = [.english], totalXP: Int = 0, activity: [String: DayActivity] = [:],
                completedLessons: Set<String> = [], lessonAccuracy: [String: Double] = [:], cards: [String: CardState] = [:],
                savedWords: [String] = [], isPremium: Bool = false) {
        self.name = name; self.email = email; self.createdAt = createdAt; self.dailyGoalMinutes = dailyGoalMinutes
        self.languages = languages; self.totalXP = totalXP; self.activity = activity; self.completedLessons = completedLessons
        self.lessonAccuracy = lessonAccuracy; self.cards = cards; self.savedWords = savedWords; self.isPremium = isPremium
    }
}

// MARK: - Tính toán trên tiến độ (thuần, dễ test)

public enum DayKey {
    /// Khoá ngày yyyy-MM-dd theo lịch truyền vào (mặc định lịch của máy)
    public static func key(for date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
    /// Ngày từ khoá yyyy-MM-dd
    public static func date(_ key: String, calendar: Calendar = .current) -> Date? {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }
}

extension LearnerProgress {
    /// Ghi nhận một buổi học
    public mutating func record(minutes: Int, xp: Int, lessons: Int = 0, at date: Date, calendar: Calendar = .current) {
        let key = DayKey.key(for: date, calendar: calendar)
        var day = activity[key] ?? DayActivity()
        day.minutes += minutes; day.xp += xp; day.lessons += lessons
        activity[key] = day
        totalXP += xp
    }

    /// Số ngày học liên tiếp tính tới hôm nay. Hôm nay chưa học thì vẫn giữ chuỗi tới hôm qua.
    public func streak(at date: Date, calendar: Calendar = .current) -> Int {
        func studied(_ d: Date) -> Bool { (activity[DayKey.key(for: d, calendar: calendar)]?.minutes ?? 0) > 0 }
        var day = calendar.startOfDay(for: date)
        if !studied(day) { day = calendar.date(byAdding: .day, value: -1, to: day) ?? day }
        var count = 0
        while studied(day) {
            count += 1
            guard let prev = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        return count
    }

    public func minutes(on date: Date, calendar: Calendar = .current) -> Int {
        activity[DayKey.key(for: date, calendar: calendar)]?.minutes ?? 0
    }

    /// Số phút học từ Thứ Hai tới Chủ Nhật của tuần chứa `date`
    public func weekMinutes(containing date: Date, calendar: Calendar = .current) -> [Int] {
        var cal = calendar; cal.firstWeekday = 2
        guard let start = cal.dateInterval(of: .weekOfYear, for: date)?.start else { return Array(repeating: 0, count: 7) }
        return (0..<7).map { i in minutes(on: cal.date(byAdding: .day, value: i, to: start) ?? start, calendar: cal) }
    }

    /// Thẻ đến hạn ôn, sớm nhất trước
    public func dueCardIDs(at date: Date) -> [String] {
        cards.filter { $0.value.due <= date }.sorted { $0.value.due < $1.value.due }.map(\.key)
    }

    public var masteredCount: Int { cards.values.filter { $0.mastery == .mastered }.count }

    /// Gộp tiến độ của hai thiết bị mà không mất dữ liệu nào:
    /// mỗi ngày lấy số lớn hơn, bài đã học là hợp của hai bên, thẻ ôn lấy bản đã ôn nhiều hơn.
    /// Thông tin tài khoản (tên, email, mục tiêu…) lấy theo `self` — bản đang dùng trên máy.
    public func merged(with other: LearnerProgress) -> LearnerProgress {
        var r = self
        r.createdAt = min(createdAt, other.createdAt)
        for (key, day) in other.activity {
            let mine = activity[key] ?? DayActivity()
            r.activity[key] = DayActivity(minutes: max(mine.minutes, day.minutes), xp: max(mine.xp, day.xp), lessons: max(mine.lessons, day.lessons))
        }
        // XP ngoài nhật ký ngày (nếu có) được giữ theo bên lớn hơn
        let dayXP = r.activity.values.reduce(0) { $0 + $1.xp }
        let extra = max(totalXP - activity.values.reduce(0) { $0 + $1.xp }, other.totalXP - other.activity.values.reduce(0) { $0 + $1.xp }, 0)
        r.totalXP = dayXP + extra
        r.completedLessons.formUnion(other.completedLessons)
        for (id, acc) in other.lessonAccuracy { r.lessonAccuracy[id] = max(acc, lessonAccuracy[id] ?? 0) }
        for (id, card) in other.cards {
            guard let mine = cards[id] else { r.cards[id] = card; continue }
            let otherAhead = (card.reps + card.lapses, card.due) > (mine.reps + mine.lapses, mine.due)
            if otherAhead { r.cards[id] = card }
        }
        for id in other.savedWords where !r.savedWords.contains(id) { r.savedWords.append(id) }
        for lang in other.languages where !r.languages.contains(lang) { r.languages.append(lang) }
        if let theirs = other.reminders, (other.remindersUpdatedAt ?? .distantPast) > (remindersUpdatedAt ?? .distantPast) || reminders == nil {
            r.reminders = theirs; r.remindersUpdatedAt = other.remindersUpdatedAt
        }
        if let theirs = other.mixups {
            var m = mixups ?? [:]
            for (id, n) in theirs { m[id] = max(n, m[id] ?? 0) }
            r.mixups = m
        }
        return r
    }
}
