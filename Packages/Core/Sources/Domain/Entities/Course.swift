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

/// Một chữ Hán và các từ trong kho có chứa nó (tạo từ nội dung khoá học)
public struct HanziInfo: Hashable, Sendable, Identifiable {
    public var id: String { character }
    public let character: String
    /// Âm Hán Việt, pinyin, nghĩa — lấy từ từ một chữ, hoặc tách theo âm tiết của từ ghép
    public var hanViet: String?
    public var pinyin: String?
    public var meaning: String?
    public var words: [Word]
    public init(character: String, hanViet: String?, pinyin: String?, meaning: String?, words: [Word]) {
        self.character = character; self.hanViet = hanViet; self.pinyin = pinyin; self.meaning = meaning; self.words = words
    }

    /// Dựng danh sách chữ Hán từ kho từ (chữ giản thể của tiếng Trung)
    public static func build(from entries: [VocabularyEntry], learned: Set<String> = []) -> [HanziInfo] {
        func isHan(_ ch: Character) -> Bool { ch.unicodeScalars.allSatisfy { (0x4E00...0x9FFF).contains($0.value) } }
        var byChar: [String: [VocabularyEntry]] = [:]
        var order: [String] = []
        for e in entries {
            for ch in e.word.chinese where isHan(ch) {
                let c = String(ch)
                if byChar[c] == nil { order.append(c) }
                if !(byChar[c]?.contains { $0.id == e.id } ?? false) { byChar[c, default: []].append(e) }
            }
        }
        let infos = order.map { c -> HanziInfo in
            let list = byChar[c] ?? []
            var hv: String?, py: String?, meaning: String?
            if let single = list.first(where: { $0.word.chinese == c }) {
                hv = single.word.hanViet; py = single.word.pinyin; meaning = single.word.vietnamese
            }
            // Tách âm tiết của từ ghép khi số âm tiết khớp số chữ
            for e in list where hv == nil || py == nil {
                let chars = e.word.chinese.filter(isHan).map(String.init)
                guard let i = chars.firstIndex(of: c) else { continue }
                if hv == nil, let h = e.word.hanViet?.split(separator: " "), h.count == chars.count { hv = String(h[i]) }
                if py == nil, let p = e.word.pinyin?.split(separator: " "), p.count == chars.count { py = String(p[i]) }
            }
            return HanziInfo(character: c, hanViet: hv, pinyin: py, meaning: meaning, words: list.map(\.word))
        }
        // Chữ người học đã gặp trước, rồi chữ có nhiều từ ghép
        return infos.sorted { a, b in
            let la = a.words.contains { learned.contains($0.id) }, lb = b.words.contains { learned.contains($0.id) }
            if la != lb { return la }
            return a.words.count > b.words.count
        }
    }
}

/// Một bậc trong bài kiểm tra trình độ (ứng với một bộ từ của khoá học)
public struct PlacementLevel: Hashable, Sendable {
    public let unitID: String
    public let title: String
    public let questions: [Exercise]
    public init(unitID: String, title: String, questions: [Exercise]) { self.unitID = unitID; self.title = title; self.questions = questions }
}

/// Một cặp bẫy người học từng chọn sai
public struct MixupEntry: Hashable, Sendable, Identifiable {
    public var id: String { pair.id }
    public let pair: TrapPair
    public let misses: Int
    public init(pair: TrapPair, misses: Int) { self.pair = pair; self.misses = misses }
}

/// Thanh điệu tiếng Trung đọc từ dấu của pinyin
public enum ToneMarks {
    private static let marks: [Character: Int] = [
        "ā": 1, "ē": 1, "ī": 1, "ō": 1, "ū": 1, "ǖ": 1, "á": 2, "é": 2, "í": 2, "ó": 2, "ú": 2, "ǘ": 2,
        "ǎ": 3, "ě": 3, "ǐ": 3, "ǒ": 3, "ǔ": 3, "ǚ": 3, "à": 4, "è": 4, "ì": 4, "ò": 4, "ù": 4, "ǜ": 4,
    ]
    /// Thanh của các dấu xuất hiện trong pinyin, theo thứ tự (âm tiết không dấu = thanh nhẹ, bỏ qua)
    public static func tones(_ pinyin: String) -> [Int] { pinyin.lowercased().compactMap { marks[$0] } }

    /// Đường cao độ mẫu (vị trí 0…1, cao độ 1…5) cho dãy thanh
    public static func contour(_ tones: [Int]) -> [(Double, Double)] {
        guard !tones.isEmpty else { return [] }
        let shapes: [Int: [Double]] = [1: [5, 5], 2: [3, 5], 3: [2, 1, 4], 4: [5, 1]]
        let n = Double(tones.count)
        return tones.enumerated().flatMap { i, t -> [(Double, Double)] in
            let pts = shapes[t] ?? [3, 3]
            return pts.enumerated().map { j, v in ((Double(i) + Double(j) / Double(max(pts.count - 1, 1)) * 0.9) / n, v) }
        }
    }

    public static func name(_ tone: Int) -> String {
        ["", "thanh 1 (ngang)", "thanh 2 (lên)", "thanh 3 (xuống rồi lên)", "thanh 4 (xuống)"][min(max(tone, 0), 4)]
    }
}
