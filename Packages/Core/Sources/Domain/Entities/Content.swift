import Foundation

// MARK: - Báo & trò chơi


public struct Article: Identifiable, Hashable, Codable, Sendable {
    public let id: String; public var language: Language; public var title: String; public var vietnameseTitle: String
    public var level: String; public var minutes: Int; public var glyph: String
    /// Nội dung bài: mỗi đoạn là một câu gốc + cách đọc + nghĩa tiếng Việt
    public var paragraphs: [Sentence]
    public init(id: String, language: Language, title: String, vietnameseTitle: String, level: String, minutes: Int, glyph: String,
                paragraphs: [Sentence] = []) {
        self.id = id; self.language = language; self.title = title; self.vietnameseTitle = vietnameseTitle; self.level = level
        self.minutes = minutes; self.glyph = glyph; self.paragraphs = paragraphs
    }
}

public struct GameInfo: Identifiable, Hashable, Sendable {
    public enum Kind: String, Sendable { case triple, connect, trap, rain, kana, radical, wordle, typing, sentence, listen, bingo, versus }
    public let id: String; public var kind: Kind; public var title: String; public var tag: String; public var isNew: Bool
    public init(id: String, kind: Kind, title: String, tag: String, isNew: Bool = false) {
        self.id = id; self.kind = kind; self.title = title; self.tag = tag; self.isNew = isNew
    }
}

public struct DailyGame: Identifiable, Hashable, Sendable {
    public let id: String; public var kind: GameInfo.Kind; public var title: String; public var source: String; public var score: String?
    public init(id: String, kind: GameInfo.Kind, title: String, source: String, score: String? = nil) {
        self.id = id; self.kind = kind; self.title = title; self.source = source; self.score = score
    }
}

/// Nội dung đang có trên máy (học được khi không có mạng)
public struct OfflineContentInfo: Hashable, Sendable {
    public var version: Int; public var words: Int; public var units: Int; public var lessons: Int; public var articles: Int; public var bytes: Int
    public init(version: Int, words: Int, units: Int, lessons: Int, articles: Int, bytes: Int) {
        self.version = version; self.words = words; self.units = units; self.lessons = lessons; self.articles = articles; self.bytes = bytes
    }
}
