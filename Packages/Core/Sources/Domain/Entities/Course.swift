import Foundation

// MARK: - Nội dung khoá học

/// Câu ví dụ trong một ngôn ngữ, kèm cách đọc và nghĩa tiếng Việt.
/// `tokens` là các mảnh để làm bài sắp xếp câu (đã tách sẵn, nhất là với tiếng Nhật/Trung không có dấu cách).
public struct Sentence: Codable, Hashable, Sendable {
    public var text: String
    public var reading: String?
    public var vietnamese: String
    public var tokens: [String]
    public init(text: String, reading: String? = nil, vietnamese: String, tokens: [String]) {
        self.text = text; self.reading = reading; self.vietnamese = vietnamese; self.tokens = tokens
    }
}

/// Một mục từ trong kho nội dung: từ tam ngữ + câu ví dụ cho từng ngôn ngữ
public struct VocabularyEntry: Codable, Hashable, Sendable, Identifiable {
    public var word: Word
    public var sentences: [Language: Sentence]
    public var id: String { word.id }
    public init(word: Word, sentences: [Language: Sentence]) { self.word = word; self.sentences = sentences }
}

public struct CourseUnit: Codable, Hashable, Sendable, Identifiable {
    public var id: String
    public var title: String
    public var icon: String
    /// Mỗi phần tử là danh sách id từ của một bài
    public var lessons: [[String]]
    public init(id: String, title: String, icon: String, lessons: [[String]]) {
        self.id = id; self.title = title; self.icon = icon; self.lessons = lessons
    }
}

/// Toàn bộ nội dung đóng gói trong app
public struct CourseContent: Codable, Hashable, Sendable {
    public var version: Int
    public var entries: [VocabularyEntry]
    public var units: [CourseUnit]
    public var articles: [Article]
    /// Cặp bẫy Nhật – Trung (chữ giống, nghĩa khác) cho trò "Cặp bẫy". Bản nội dung cũ không có thì nil.
    public var traps: [TrapPair]?
    public init(version: Int, entries: [VocabularyEntry], units: [CourseUnit], articles: [Article], traps: [TrapPair]? = nil) {
        self.version = version; self.entries = entries; self.units = units; self.articles = articles; self.traps = traps
    }

    public func entry(_ id: String) -> VocabularyEntry? { entries.first { $0.id == id } }

    /// Id bài học có dạng "<ngôn ngữ>.<unit>.<số bài>", ví dụ "en.travel.2"
    public static func lessonID(language: Language, unit: CourseUnit, index: Int) -> String {
        "\(language.rawValue).\(unit.id).\(index)"
    }
}

// MARK: - Phiên học

/// Một câu hỏi trong bài học
public struct Exercise: Identifiable, Hashable, Sendable {
    public enum Kind: String, Hashable, Sendable {
        /// Nhìn từ ngoại ngữ, chọn nghĩa tiếng Việt
        case chooseMeaning
        /// Nhìn nghĩa tiếng Việt, chọn từ ngoại ngữ
        case chooseWord
        /// Nghe, chọn từ vừa nghe
        case listenChoose
        /// Sắp xếp các mảnh thành câu
        case sentenceBuild
        /// Điền từ còn thiếu vào câu
        case fillBlank
        /// Nghe rồi gõ lại câu
        case dictation
        /// Đọc to câu mẫu
        case speaking
    }

    public var id: String
    public var kind: Kind
    public var language: Language
    public var wordID: String
    /// Nội dung câu hỏi hiển thị (hoặc đọc lên với bài nghe)
    public var prompt: String
    public var promptReading: String?
    /// Gợi ý/nghĩa hiển thị phụ
    public var hint: String?
    public var options: [String]
    /// Đáp án đúng. Với sắp xếp câu là các mảnh nối bằng "\u{1F}"
    public var answer: String

    public init(id: String, kind: Kind, language: Language, wordID: String, prompt: String, promptReading: String? = nil,
                hint: String? = nil, options: [String] = [], answer: String) {
        self.id = id; self.kind = kind; self.language = language; self.wordID = wordID; self.prompt = prompt
        self.promptReading = promptReading; self.hint = hint; self.options = options; self.answer = answer
    }

    public static let tokenSeparator = "\u{1F}"
    public var answerTokens: [String] { answer.components(separatedBy: Exercise.tokenSeparator) }
}

public struct LessonSession: Hashable, Sendable {
    public var lesson: Lesson
    public var exercises: [Exercise]
    public var words: [Word]
    public init(lesson: Lesson, exercises: [Exercise], words: [Word]) { self.lesson = lesson; self.exercises = exercises; self.words = words }
}

/// Chữ Hán viết gần giống nhau ở tiếng Nhật và tiếng Trung nhưng nghĩa khác hẳn
public struct TrapPair: Codable, Hashable, Sendable, Identifiable {
    public let id: String
    public var japanese: String; public var japaneseReading: String; public var japaneseMeaning: String
    public var chinese: String; public var chineseReading: String; public var chineseMeaning: String
    public var tip: String?
    public init(id: String, japanese: String, japaneseReading: String, japaneseMeaning: String,
                chinese: String, chineseReading: String, chineseMeaning: String, tip: String? = nil) {
        self.id = id; self.japanese = japanese; self.japaneseReading = japaneseReading; self.japaneseMeaning = japaneseMeaning
        self.chinese = chinese; self.chineseReading = chineseReading; self.chineseMeaning = chineseMeaning; self.tip = tip
    }
}
