import Foundation

// MARK: - Người dùng & tiến độ

public struct UserProfile: Hashable, Codable, Sendable {
    public var name: String
    public var email: String
    public var since: String
    public var isPremium: Bool
    public var premiumUntil: Date?
    public var streakDays: Int
    public var masteredWords: Int
    public var badges: Int
    public var dailyGoalMinutes: Int
    public var todayMinutes: Int
    public var languages: [Language]
    public var referralCode: String
    /// Gói Premium đang dùng (product ID), nil nếu không có
    public var premiumProductId: String? = nil
    public init(name: String, email: String, since: String, isPremium: Bool, premiumUntil: Date?, streakDays: Int, masteredWords: Int,
                badges: Int, dailyGoalMinutes: Int, todayMinutes: Int, languages: [Language], referralCode: String) {
        self.name = name; self.email = email; self.since = since; self.isPremium = isPremium; self.premiumUntil = premiumUntil
        self.streakDays = streakDays; self.masteredWords = masteredWords; self.badges = badges; self.dailyGoalMinutes = dailyGoalMinutes
        self.todayMinutes = todayMinutes; self.languages = languages; self.referralCode = referralCode
    }
}

public struct LanguageProgress: Identifiable, Hashable, Sendable {
    public var id: Language { language }
    public var language: Language
    public var label: String
    public var value: Double
    public init(language: Language, label: String, value: Double) { self.language = language; self.label = label; self.value = value }
}

public struct Badge: Identifiable, Hashable, Sendable {
    public let id: String; public var title: String; public var detail: String; public var icon: String; public var unlocked: Bool
    public init(id: String, title: String, detail: String, icon: String, unlocked: Bool) {
        self.id = id; self.title = title; self.detail = detail; self.icon = icon; self.unlocked = unlocked
    }
}

public struct LeaderboardEntry: Identifiable, Hashable, Sendable {
    public var id: Int { rank }
    public var rank: Int; public var name: String; public var xp: Int; public var isMe: Bool
    public init(rank: Int, name: String, xp: Int, isMe: Bool = false) { self.rank = rank; self.name = name; self.xp = xp; self.isMe = isMe }
}

/// Tổng kết năm học (màn "Năm của bạn")
public struct YearSummary: Hashable, Sendable {
    public var year: Int; public var name: String
    public var wordsLearned: Int; public var minutes: Int; public var lessons: Int; public var activeDays: Int; public var longestStreak: Int
    /// Từ ôn nhiều nhất
    public var topWord: Word?
    public init(year: Int, name: String, wordsLearned: Int, minutes: Int, lessons: Int, activeDays: Int, longestStreak: Int, topWord: Word?) {
        self.year = year; self.name = name; self.wordsLearned = wordsLearned; self.minutes = minutes; self.lessons = lessons
        self.activeDays = activeDays; self.longestStreak = longestStreak; self.topWord = topWord
    }
}
