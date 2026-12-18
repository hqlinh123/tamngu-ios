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
