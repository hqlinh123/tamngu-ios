import Foundation

// MARK: - Ngôn ngữ & trình độ

public enum Language: String, CaseIterable, Codable, Sendable, Hashable, Identifiable {
    case english = "en", japanese = "ja", chinese = "zh"
    public var id: String { rawValue }
    public var vietnameseName: String {
        switch self { case .english: return "Tiếng Anh"; case .japanese: return "Tiếng Nhật"; case .chinese: return "Tiếng Trung" }
    }
    public var shortName: String {
        switch self { case .english: return "Anh"; case .japanese: return "Nhật"; case .chinese: return "Trung" }
    }
    public var glyph: String {
        switch self { case .english: return "Aa"; case .japanese: return "あ"; case .chinese: return "中" }
    }
    public var code: String {
        switch self { case .english: return "EN"; case .japanese: return "JP"; case .chinese: return "ZH" }
    }
    /// Mã BCP-47 cho giọng đọc
    public var speechLocale: String {
        switch self { case .english: return "en-US"; case .japanese: return "ja-JP"; case .chinese: return "zh-CN" }
    }
    public var examTracks: String {
        switch self {
        case .english: return "IELTS · TOEIC · Giao tiếp"
        case .japanese: return "JLPT N5 → N1 · Kana · Kanji"
        case .chinese: return "HSK 1 → 6 · Pinyin · Hán tự"
        }
    }
}

public enum Proficiency: String, CaseIterable, Codable, Sendable {
    case beginner = "Mới bắt đầu", elementary = "Sơ cấp", intermediate = "Trung cấp", advanced = "Nâng cao"
}

/// Cho phép dùng Language làm khoá của dictionary khi mã hoá JSON (thành object {"en": …})
extension Language: CodingKeyRepresentable {}
