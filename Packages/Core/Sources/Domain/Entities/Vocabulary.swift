import Foundation

// MARK: - Từ vựng

/// Một nghĩa tiếng Việt, kèm cách nói ở cả 3 ngôn ngữ
public struct Word: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public var vietnamese: String
    public var english: String
    public var ipa: String?
    public var japanese: String
    public var kana: String?
    public var romaji: String?
    public var chinese: String
    public var pinyin: String?
    public var hanViet: String?
    public var partOfSpeech: String?
    public var level: String?
    public var examples: [Example]
    public var collocations: [String]
    public var mastery: Mastery

    public enum Mastery: String, Codable, Sendable { case new, learning, mastered }

    public struct Example: Hashable, Codable, Sendable {
        public var text: String
        public var translation: String
        public init(_ text: String, _ translation: String) { self.text = text; self.translation = translation }
    }

    public init(id: String, vietnamese: String, english: String, ipa: String? = nil, japanese: String, kana: String? = nil,
                romaji: String? = nil, chinese: String, pinyin: String? = nil, hanViet: String? = nil,
                partOfSpeech: String? = nil, level: String? = nil, examples: [Example] = [], collocations: [String] = [],
                mastery: Mastery = .new) {
        self.id = id; self.vietnamese = vietnamese; self.english = english; self.ipa = ipa; self.japanese = japanese
        self.kana = kana; self.romaji = romaji; self.chinese = chinese; self.pinyin = pinyin; self.hanViet = hanViet
        self.partOfSpeech = partOfSpeech; self.level = level; self.examples = examples; self.collocations = collocations; self.mastery = mastery
    }
}

public struct Deck: Identifiable, Hashable, Codable, Sendable {
    public enum Source: String, Codable, Sendable { case topic, mistakes, article, goal, ai }
    public let id: String
    public var title: String
    public var subtitle: String
    public var wordCount: Int
    public var progress: Double
    public var source: Source
    public var icon: String
    public init(id: String, title: String, subtitle: String, wordCount: Int, progress: Double = 0, source: Source, icon: String) {
        self.id = id; self.title = title; self.subtitle = subtitle; self.wordCount = wordCount; self.progress = progress; self.source = source; self.icon = icon
    }
}

/// Mức nhớ khi ôn thẻ (lặp lại ngắt quãng)
public enum ReviewGrade: String, CaseIterable, Sendable {
    case again = "Quên", hard = "Khó", good = "Nhớ", easy = "Dễ"
    /// Khoảng thời gian tới lần ôn sau (giây) — thuật toán SM-2 rút gọn
    public func nextInterval(previous: TimeInterval) -> TimeInterval {
        switch self {
        case .again: return 60
        case .hard: return max(6 * 60, previous * 1.2)
        case .good: return max(86_400, previous * 2.5)
        case .easy: return max(4 * 86_400, previous * 3.5)
        }
    }
    public var intervalLabel: String {
        switch self { case .again: return "< 1 phút"; case .hard: return "6 phút"; case .good: return "1 ngày"; case .easy: return "4 ngày" }
    }
}
