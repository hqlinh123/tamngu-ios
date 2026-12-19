import Foundation

// MARK: - Sinh ngẫu nhiên có hạt giống (cùng bài → cùng thứ tự câu hỏi, dễ test)

public struct SeededGenerator: RandomNumberGenerator, Sendable {
    private var state: UInt64
    public init(seed: UInt64) { state = seed == 0 ? 0x9E37_79B9_7F4A_7C15 : seed }
    /// Hạt giống ổn định từ một chuỗi (không dùng hashValue vì thay đổi mỗi lần chạy)
    public init(string: String) {
        var h: UInt64 = 0xcbf2_9ce4_8422_2325
        for b in string.utf8 { h ^= UInt64(b); h = h &* 0x100_0000_01b3 }
        self.init(seed: h)
    }
    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

// MARK: - Cách viết một từ trong từng ngôn ngữ

extension Word {
    public func surface(in language: Language) -> String {
        switch language { case .english: english; case .japanese: japanese; case .chinese: chinese }
    }
    public func reading(in language: Language) -> String? {
        switch language { case .english: ipa; case .japanese: kana; case .chinese: pinyin }
    }
}

// MARK: - Sinh bài tập

/// Sinh câu hỏi cho một bài học từ danh sách từ của bài. Thuần, không phụ thuộc giao diện hay lưu trữ.
public enum ExerciseGenerator {
    /// - Parameters:
    ///   - lessonWords: các từ của bài (thường 4–6 từ)
    ///   - pool: toàn bộ kho từ, để lấy phương án nhiễu
    public static func make(lessonID: String, language: Language, lessonWords: [VocabularyEntry],
                            pool: [VocabularyEntry]) -> [Exercise] {
        var rng = SeededGenerator(string: lessonID)
        var items: [Exercise] = []
        let others = pool.filter { e in !lessonWords.contains { $0.id == e.id } }

        func distractors(_ entry: VocabularyEntry, _ value: (Word) -> String, count: Int = 3) -> [String] {
            let candidates = (lessonWords + others).filter { $0.id != entry.id }.map { value($0.word) }
            var unique: [String] = []
            for c in candidates.shuffled(using: &rng) where c != value(entry.word) && !unique.contains(c) {
                unique.append(c)
                if unique.count == count { break }
            }
            return unique
        }

        for (i, entry) in lessonWords.enumerated() {
            let w = entry.word
            // 1. Nhìn từ → chọn nghĩa
            items.append(Exercise(
                id: "\(lessonID).m\(i)", kind: .chooseMeaning, language: language, wordID: w.id,
                prompt: w.surface(in: language), promptReading: w.reading(in: language),
                options: (distractors(entry, \.vietnamese) + [w.vietnamese]).shuffled(using: &rng), answer: w.vietnamese))
            // 2. Nhìn nghĩa → chọn từ (từ chẵn) hoặc nghe → chọn từ (từ lẻ)
            let kind: Exercise.Kind = i.isMultiple(of: 2) ? .chooseWord : .listenChoose
            items.append(Exercise(
                id: "\(lessonID).w\(i)", kind: kind, language: language, wordID: w.id,
                prompt: kind == .chooseWord ? w.vietnamese : w.surface(in: language),
                options: (distractors(entry, { $0.surface(in: language) }) + [w.surface(in: language)]).shuffled(using: &rng),
                answer: w.surface(in: language)))
        }

        // 3. Bài tập câu: lấy tối đa 3 từ có câu ví dụ
        let withSentences = lessonWords.filter { $0.sentences[language] != nil }
        let sentenceKinds: [Exercise.Kind] = language == .english
            ? [.sentenceBuild, .fillBlank, .dictation, .speaking]
            : [.sentenceBuild, .fillBlank, .speaking]
        for (i, entry) in withSentences.prefix(sentenceKinds.count).enumerated() {
            guard let s = entry.sentences[language] else { continue }
            let w = entry.word
            let surface = w.surface(in: language)
            switch sentenceKinds[i] {
            case .sentenceBuild:
                let extra = others.compactMap { $0.sentences[language]?.tokens.randomElement(using: &rng) }
                    .filter { !s.tokens.contains($0) }.prefix(2)
                items.append(Exercise(
                    id: "\(lessonID).s\(i)", kind: .sentenceBuild, language: language, wordID: w.id,
                    prompt: s.vietnamese, options: (s.tokens + extra).shuffled(using: &rng),
                    answer: s.tokens.joined(separator: Exercise.tokenSeparator)))
            case .fillBlank where s.text.contains(surface):
                items.append(Exercise(
                    id: "\(lessonID).f\(i)", kind: .fillBlank, language: language, wordID: w.id,
                    prompt: s.text.replacingOccurrences(of: surface, with: "＿＿"), hint: s.vietnamese,
                    options: (distractors(entry, { $0.surface(in: language) }) + [surface]).shuffled(using: &rng),
                    answer: surface))
            case .dictation:
                items.append(Exercise(
                    id: "\(lessonID).d\(i)", kind: .dictation, language: language, wordID: w.id,
                    prompt: s.text, hint: s.vietnamese, answer: s.text))
            case .speaking:
                items.append(Exercise(
                    id: "\(lessonID).p\(i)", kind: .speaking, language: language, wordID: w.id,
                    prompt: s.text, promptReading: s.reading, hint: s.vietnamese, answer: s.text))
            default:
                continue
            }
        }
        // Trộn nhưng giữ câu "nhìn từ → chọn nghĩa" của từng từ đứng trước các câu khác về từ đó
        let intro = items.filter { $0.kind == .chooseMeaning }
        let rest = items.filter { $0.kind != .chooseMeaning }.shuffled(using: &rng)
        return intro + rest
    }
}

extension ExerciseGenerator {
    /// Phiên luyện một dạng bài (sắp câu, điền từ, chính tả, nói) từ các từ có câu ví dụ
    public static func practice(kind: Exercise.Kind, language: Language, entries: [VocabularyEntry], pool: [VocabularyEntry],
                                seed: String, count: Int = 6) -> [Exercise] {
        var rng = SeededGenerator(string: seed)
        var items: [Exercise] = []
        for (i, entry) in entries.shuffled(using: &rng).enumerated() {
            guard items.count < count, let s = entry.sentences[language] else { continue }
            let w = entry.word, surface = w.surface(in: language)
            let id = "\(seed).\(i)"
            switch kind {
            case .sentenceBuild where !s.tokens.isEmpty:
                let extra = pool.filter { $0.id != entry.id }.compactMap { $0.sentences[language]?.tokens.randomElement(using: &rng) }
                    .filter { !s.tokens.contains($0) }.prefix(2)
                items.append(Exercise(id: id, kind: .sentenceBuild, language: language, wordID: w.id, prompt: s.vietnamese,
                                      options: (s.tokens + extra).shuffled(using: &rng), answer: s.tokens.joined(separator: Exercise.tokenSeparator)))
            case .fillBlank where s.text.contains(surface):
                let wrong = pool.filter { $0.id != entry.id }.map { $0.word.surface(in: language) }.filter { $0 != surface }
                var opts: [String] = []
                for o in wrong.shuffled(using: &rng) where !opts.contains(o) { opts.append(o); if opts.count == 3 { break } }
                items.append(Exercise(id: id, kind: .fillBlank, language: language, wordID: w.id,
                                      prompt: s.text.replacingOccurrences(of: surface, with: "＿＿"), hint: s.vietnamese,
                                      options: (opts + [surface]).shuffled(using: &rng), answer: surface))
            case .dictation:
                items.append(Exercise(id: id, kind: .dictation, language: language, wordID: w.id, prompt: s.text, hint: s.vietnamese, answer: s.text))
            case .speaking:
                items.append(Exercise(id: id, kind: .speaking, language: language, wordID: w.id, prompt: s.text, promptReading: s.reading,
                                      hint: s.vietnamese, answer: s.text))
            default: continue
            }
        }
        return items
    }
}

// MARK: - Chấm bài

public enum ExerciseGrader {
    /// Ngưỡng giống nhau tối thiểu để bài nói được tính là đúng
    public static let speakingThreshold = 0.7

    public static func isCorrect(_ exercise: Exercise, response: String) -> Bool {
        switch exercise.kind {
        case .chooseMeaning, .chooseWord, .listenChoose, .fillBlank, .sentenceBuild:
            return response == exercise.answer
        case .dictation:
            return normalize(response, exercise.language) == normalize(exercise.answer, exercise.language)
        case .speaking:
            return similarity(response, exercise.answer, language: exercise.language) >= speakingThreshold
                && missedWords(exercise, response: response).isEmpty
        }
    }

    /// Từ phụ tiếng Anh: nói thiếu/sai vẫn chấp nhận (máy nhận dạng hay nuốt các từ này)
    static let englishFunctionWords: Set<String> = [
        "a", "an", "the", "is", "are", "am", "was", "were", "be", "been", "to", "of", "in", "on", "at", "and", "or",
        "it", "its", "i", "you", "he", "she", "we", "they", "me", "him", "us", "them", "my", "your", "his", "her",
        "our", "their", "this", "that", "do", "does", "did", "for", "with", "so", "but", "as", "by", "from",
    ]

    /// Từ chính (tiếng Anh) trong câu mẫu mà người học chưa nói đúng. Rỗng với tiếng Nhật/Trung.
    /// Một từ được tính là đã nói nếu câu nghe được có từ giống ≥ 75% (chấp nhận lệch nhẹ như "parks").
    public static func missedWords(_ exercise: Exercise, response: String) -> [String] {
        guard exercise.language == .english else { return [] }
        let heard = normalize(response, .english).split(separator: " ").map(String.init)
        return normalize(exercise.answer, .english).split(separator: " ").map(String.init)
            .filter { !englishFunctionWords.contains($0) }
            .filter { word in !heard.contains { wordSimilarity($0, word) >= 0.75 } }
    }

    static func wordSimilarity(_ a: String, _ b: String) -> Double {
        let u = a.map(String.init), v = b.map(String.init)
        guard !u.isEmpty || !v.isEmpty else { return 1 }
        return 1 - Double(levenshtein(u, v)) / Double(max(u.count, v.count))
    }

    /// Bỏ dấu câu, chữ hoa, khoảng trắng thừa
    public static func normalize(_ text: String, _ language: Language) -> String {
        let kept = text.lowercased().unicodeScalars.filter {
            CharacterSet.letters.contains($0) || CharacterSet.decimalDigits.contains($0) || $0 == " " || $0 == "'"
        }
        let s = String(String.UnicodeScalarView(kept))
        if language == .english {
            return s.split(separator: " ").joined(separator: " ").replacingOccurrences(of: "'", with: "")
        }
        return s.replacingOccurrences(of: " ", with: "")
    }

    /// Độ giống nhau 0…1 dựa trên khoảng cách Levenshtein (theo từ với tiếng Anh, theo chữ với tiếng Nhật/Trung)
    public static func similarity(_ a: String, _ b: String, language: Language) -> Double {
        let x = normalize(a, language), y = normalize(b, language)
        let u: [String] = language == .english ? x.split(separator: " ").map(String.init) : x.map(String.init)
        let v: [String] = language == .english ? y.split(separator: " ").map(String.init) : y.map(String.init)
        guard !u.isEmpty || !v.isEmpty else { return 1 }
        let d = levenshtein(u, v)
        return max(0, 1 - Double(d) / Double(max(u.count, v.count)))
    }

    static func levenshtein(_ a: [String], _ b: [String]) -> Int {
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }
        var prev = Array(0...b.count)
        for i in 1...a.count {
            var cur = [i] + Array(repeating: 0, count: b.count)
            for j in 1...b.count {
                cur[j] = min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1))
            }
            prev = cur
        }
        return prev[b.count]
    }

    /// Điểm kinh nghiệm cho một bài: 10 điểm hoàn thành + 1 điểm mỗi câu đúng + 5 điểm nếu đúng hết
    public static func xp(correct: Int, total: Int) -> Int {
        10 + correct + (total > 0 && correct == total ? 5 : 0)
    }
}
