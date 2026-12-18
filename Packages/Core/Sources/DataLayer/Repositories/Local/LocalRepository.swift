import Foundation
import Domain

/// Hiện thực các repository bằng dữ liệu trên máy: nội dung khoá học đóng gói sẵn + tiến độ lưu file.
/// App chạy đầy đủ khi không có mạng; backend (giai đoạn 2) sẽ đồng bộ cùng dữ liệu này.
public struct LocalRepository: Sendable {
    public let content: ContentSource
    public let store: ProgressStore
    public let events: EventReporter
    let now: @Sendable () -> Date
    let calendar: Calendar

    /// Mẫu câu và cài đặt mặc định nhắc học (từ trang quản trị)
    let reminderConfigSource: @Sendable () async -> ReminderConfig

    public init(content: ContentSource, store: ProgressStore, events: EventReporter = NoopEventReporter(),
                now: @escaping @Sendable () -> Date = { .now }, calendar: Calendar = .current,
                reminderConfig: @escaping @Sendable () async -> ReminderConfig = { .standard }) {
        self.content = content; self.store = store; self.events = events; self.now = now; self.calendar = calendar
        self.reminderConfigSource = reminderConfig
    }

    // MARK: Tiện ích nội bộ

    /// Gắn mức nhớ từ thẻ ôn tập vào từ
    func word(_ entry: VocabularyEntry, _ progress: LearnerProgress) -> Word {
        var w = entry.word
        w.mastery = progress.cards[w.id]?.mastery ?? .new
        return w
    }

    struct LessonRef { let unit: CourseUnit; let unitIndex: Int; let index: Int; let language: Language }

    func lessonRef(_ id: String, in content: CourseContent) throws -> LessonRef {
        let parts = id.split(separator: ".").map(String.init)
        guard parts.count == 3, let language = Language(rawValue: parts[0]),
              let unitIndex = content.units.firstIndex(where: { $0.id == parts[1] }),
              let index = Int(parts[2]), content.units[unitIndex].lessons.indices.contains(index - 1)
        else { throw DomainError.notFound }
        return LessonRef(unit: content.units[unitIndex], unitIndex: unitIndex, index: index, language: language)
    }

    func lessons(for language: Language, content: CourseContent, progress: LearnerProgress) -> [Lesson] {
        var result: [Lesson] = []
        var foundCurrent = false
        for (u, unit) in content.units.enumerated() {
            for (i, ids) in unit.lessons.enumerated() {
                let id = CourseContent.lessonID(language: language, unit: unit, index: i + 1)
                let state: Lesson.State
                if progress.completedLessons.contains(id) { state = .done }
                else if !foundCurrent { state = .current; foundCurrent = true }
                else { state = .locked }
                let title = ids.compactMap { content.entry($0)?.word.vietnamese.capitalizedFirst }.prefix(3).joined(separator: ", ")
                result.append(Lesson(id: id, unit: u + 1, unitTitle: unit.title, title: title, index: i + 1,
                                     total: unit.lessons.count, minutes: max(3, ids.count + 2), language: language, state: state))
            }
        }
        return result
    }
}

private extension String {
    var capitalizedFirst: String { self.prefix(1).uppercased() + String(self.dropFirst()) }
}

// MARK: - LearningRepository

extension LocalRepository: LearningRepository {
    public func courseMap(for language: Language) async throws -> [Lesson] {
        let c = try await content.content()
        return lessons(for: language, content: c, progress: await store.load())
    }

    public func currentLesson(for language: Language) async throws -> Lesson {
        let map = try await courseMap(for: language)
        guard let lesson = map.first(where: { $0.state == .current }) ?? map.last else { throw DomainError.notFound }
        return lesson
    }

    public func session(lessonID: String) async throws -> LessonSession {
        if lessonID.hasPrefix("practice.") { return try await practiceSession(lessonID) }
        let c = try await content.content()
        let ref = try lessonRef(lessonID, in: c)
        let progress = await store.load()
        let entries = ref.unit.lessons[ref.index - 1].compactMap { c.entry($0) }
        guard !entries.isEmpty else { throw DomainError.notFound }
        let lesson = lessons(for: ref.language, content: c, progress: progress).first { $0.id == lessonID }
            ?? Lesson(id: lessonID, unit: ref.unitIndex + 1, unitTitle: ref.unit.title, title: "", index: ref.index,
                      total: ref.unit.lessons.count, minutes: 5, language: ref.language, state: .current)
        let exercises = ExerciseGenerator.make(lessonID: lessonID, language: ref.language, lessonWords: entries, pool: c.entries)
        await events.track(.lessonStart, lessonID: lessonID)
        return LessonSession(lesson: lesson, exercises: exercises, words: entries.map { word($0, progress) })
    }

    /// Phiên luyện tập: id dạng "practice.<en|ja|zh|auto>.<dạng bài>" — ưu tiên từ đã học, chưa học gì thì lấy từ đầu khoá
    func practiceSession(_ id: String) async throws -> LessonSession {
        let parts = id.split(separator: ".").map(String.init)
        guard parts.count == 3, let kind = Exercise.Kind(rawValue: parts[2]) else { throw DomainError.notFound }
        let c = try await content.content(); let p = await store.load()
        let language = Language(rawValue: parts[1]) ?? p.languages.first ?? .english
        let learned = c.entries.filter { p.cards[$0.id] != nil }
        let starter = c.units.prefix(2).flatMap { $0.lessons.flatMap { $0 } }.compactMap { c.entry($0) }
        let source = learned.count >= 4 ? learned : (learned + starter.filter { e in !learned.contains { $0.id == e.id } })
        let seed = "\(id).\(DayKey.key(for: now(), calendar: calendar)).\(p.totalXP)"
        var exercises = ExerciseGenerator.practice(kind: kind, language: language, entries: source, pool: c.entries, seed: seed)
        if exercises.isEmpty { exercises = ExerciseGenerator.practice(kind: kind, language: language, entries: c.entries, pool: c.entries, seed: seed) }
        guard !exercises.isEmpty else { throw DomainError.notFound }
        let titles: [Exercise.Kind: String] = [.sentenceBuild: "Sắp xếp câu", .fillBlank: "Điền từ", .dictation: "Nghe chép chính tả", .speaking: "Luyện nói"]
        let lesson = Lesson(id: id, unit: 0, unitTitle: "Luyện tập", title: titles[kind] ?? "Luyện tập", index: 1, total: 1,
                            minutes: max(2, exercises.count), language: language, state: .current)
        let ids = Set(exercises.map(\.wordID))
        return LessonSession(lesson: lesson, exercises: exercises, words: c.entries.filter { ids.contains($0.id) }.map { word($0, p) })
    }

    public func complete(session: LessonSession, correct: Int, minutes: Int) async throws -> LessonResult {
        let total = session.exercises.count
        let accuracy = total == 0 ? 0 : Double(correct) / Double(total)
        let xp = ExerciseGrader.xp(correct: correct, total: total)
        let date = now(), cal = calendar
        let wordIDs = session.words.map(\.id)
        let lessonID = session.lesson.id
        await events.track(.lessonComplete, lessonID: lessonID, props: ["correct": String(correct), "total": String(total), "minutes": String(minutes)])
        let isPractice = lessonID.hasPrefix("practice.")
        return try await store.update { p in
            if !isPractice {
                p.completedLessons.insert(lessonID)
                p.lessonAccuracy[lessonID] = max(p.lessonAccuracy[lessonID] ?? 0, accuracy)
            }
            p.record(minutes: minutes, xp: xp, lessons: 1, at: date, calendar: cal)
            var newWords = 0
            for id in wordIDs where p.cards[id] == nil {
                // Từ vừa học: lần ôn đầu tiên sau 1 ngày (hoặc 6 phút nếu làm sai nhiều)
                p.cards[id] = CardState.new(at: date).reviewed(accuracy >= 0.8 ? .good : .hard, at: date)
                newWords += 1
            }
            return LessonResult(xp: xp, accuracy: accuracy, newWords: newWords, streak: p.streak(at: date, calendar: cal))
        }
    }

    public func placementQuestions(language: Language) async throws -> [PlacementLevel] {
        let c = try await content.content()
        return c.units.map { unit in
            let words = unit.lessons.flatMap { $0 }.compactMap { c.entry($0) }
            let qs = ExerciseGenerator.make(lessonID: "placement.\(language.rawValue).\(unit.id)", language: language, lessonWords: words, pool: c.entries)
                .filter { [.chooseMeaning, .chooseWord, .fillBlank].contains($0.kind) }
            return PlacementLevel(unitID: unit.id, title: unit.title, questions: qs)
        }.filter { !$0.questions.isEmpty }
    }

    public func applyPlacement(language: Language, unitIndex: Int) async throws {
        let c = try await content.content()
        let skipped = c.units.prefix(max(0, unitIndex)).flatMap { unit in
            unit.lessons.indices.map { CourseContent.lessonID(language: language, unit: unit, index: $0 + 1) }
        }
        try await store.update { p in
            p.completedLessons.formUnion(skipped)
            if !p.languages.contains(language) { p.languages.insert(language, at: 0) }
        }
    }

    /// Giữ cho API cũ: hoàn thành bài với độ chính xác cho sẵn
    public func complete(lessonID: String, accuracy: Double) async throws -> LessonResult {
        let s = try await session(lessonID: lessonID)
        return try await complete(session: s, correct: Int((accuracy * Double(s.exercises.count)).rounded()), minutes: 1)
    }
}

// MARK: - VocabularyRepository

extension LocalRepository: VocabularyRepository {
    public func wordOfTheDay() async throws -> Word {
        let c = try await content.content()
        guard !c.entries.isEmpty else { throw DomainError.notFound }
        let day = calendar.ordinality(of: .day, in: .era, for: now()) ?? 0
        return word(c.entries[day % c.entries.count], await store.load())
    }

    public func word(id: String) async throws -> Word {
        let c = try await content.content()
        guard let e = c.entry(id) else { throw DomainError.notFound }
        return word(e, await store.load())
    }

    /// Sổ từ: từ đã lưu (mới nhất trước) rồi tới từ đã học
    public func savedWords() async throws -> [Word] {
        let c = try await content.content(); let p = await store.load()
        let saved = p.savedWords.reversed()
        let learned = p.cards.keys.sorted().filter { !p.savedWords.contains($0) }
        return (Array(saved) + learned).compactMap { c.entry($0) }.map { word($0, p) }
    }

    public func dueCards() async throws -> [Word] {
        let c = try await content.content(); let p = await store.load()
        return p.dueCardIDs(at: now()).compactMap { c.entry($0) }.map { word($0, p) }
    }

    public func decks() async throws -> [Deck] {
        let c = try await content.content(); let p = await store.load()
        return c.units.map { unit in
            let ids = unit.lessons.flatMap { $0 }
            let learned = ids.filter { p.cards[$0] != nil }.count
            return Deck(id: unit.id, title: unit.title, subtitle: "\(ids.count) từ · đã học \(learned)", wordCount: ids.count,
                        progress: ids.isEmpty ? 0 : Double(learned) / Double(ids.count), source: .topic, icon: unit.icon)
        }
    }

    /// Bộ từ tự làm mới dựa trên tiến độ thật
    public func autoDecks() async throws -> [Deck] {
        let p = await store.load()
        let due = p.dueCardIDs(at: now()).count
        let mistakes = p.cards.values.filter { $0.lapses > 0 }.count
        let today = calendar.startOfDay(for: now())
        let newThisWeek = p.cards.values.filter { $0.reps <= 1 && $0.due > today.addingTimeInterval(-6 * 86_400) }.count
        return [
            Deck(id: "auto.due", title: "Ôn hôm nay", subtitle: "\(due) thẻ đến hạn", wordCount: due, source: .goal, icon: "clock"),
            Deck(id: "auto.mistakes", title: "Từ hay sai", subtitle: "\(mistakes) từ bạn từng quên", wordCount: mistakes, source: .mistakes, icon: "xmark"),
            Deck(id: "auto.new", title: "Từ mới trong tuần", subtitle: "\(newThisWeek) từ", wordCount: newThisWeek, source: .goal, icon: "sparkles"),
        ]
    }

    /// Tạo bộ từ theo chủ đề từ kho nội dung trên máy (AI tạo bộ từ sẽ có ở giai đoạn 3)
    public func generateDeck(topic: String) async throws -> Deck {
        let found = try await search(topic)
        guard !found.isEmpty else { throw DomainError.notFound }
        return Deck(id: "topic.\(topic.lowercased())", title: topic.prefix(1).uppercased() + topic.dropFirst(),
                    subtitle: "\(found.count) từ liên quan", wordCount: found.count, source: .ai, icon: "sparkles")
    }

    public func search(_ query: String) async throws -> [Word] {
        let q = SearchText.fold(query)
        guard !q.isEmpty else { return [] }
        let c = try await content.content(); let p = await store.load()
        let scored: [(Int, VocabularyEntry)] = c.entries.compactMap { e in
            let w = e.word
            let fields = [w.vietnamese, w.english, w.japanese, w.kana ?? "", w.romaji ?? "", w.chinese, w.pinyin ?? "", w.hanViet ?? ""]
                .map(SearchText.fold)
            if fields.contains(q) { return (0, e) }
            if fields.contains(where: { $0.hasPrefix(q) }) { return (1, e) }
            if fields.contains(where: { $0.contains(q) }) { return (2, e) }
            return nil
        }
        return scored.sorted { $0.0 < $1.0 }.map { word($0.1, p) }
    }

    public func save(_ word: Word) async throws {
        let id = word.id
        try await store.update { p in
            p.savedWords.removeAll { $0 == id }
            p.savedWords.append(id)
        }
    }

    public func grade(_ word: Word, _ grade: ReviewGrade) async throws {
        let id = word.id, date = now(), cal = calendar
        try await store.update { p in
            p.cards[id] = (p.cards[id] ?? .new(at: date)).reviewed(grade, at: date)
            p.record(minutes: 0, xp: grade == .again ? 0 : 1, at: date, calendar: cal)
        }
    }
}

/// Chuẩn hoá chuỗi để tìm kiếm: bỏ dấu tiếng Việt/pinyin, chữ thường, bỏ khoảng trắng thừa
public enum SearchText {
    public static func fold(_ s: String) -> String {
        s.folding(options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive], locale: Locale(identifier: "vi"))
            .replacingOccurrences(of: "đ", with: "d")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: - UserRepository

extension LocalRepository: UserRepository {
    public func profile() async throws -> UserProfile {
        let p = await store.load(); let date = now()
        let since = calendar.dateComponents([.month, .year], from: p.createdAt)
        let unlocked = Self.badges(for: p, at: date, calendar: calendar).filter(\.unlocked).count
        var profile = UserProfile(name: p.name, email: p.email, since: String(format: "%02d/%d", since.month ?? 1, since.year ?? 2026),
                           isPremium: p.isPremium && (p.premiumUntil.map { $0 > date } ?? true), premiumUntil: p.premiumUntil, streakDays: p.streak(at: date, calendar: calendar),
                           masteredWords: p.masteredCount, badges: unlocked, dailyGoalMinutes: p.dailyGoalMinutes,
                           todayMinutes: p.minutes(on: date, calendar: calendar), languages: p.languages,
                           referralCode: p.referralCode ?? Self.referralCode(for: p))
        if profile.isPremium { profile.premiumProductId = p.premiumProductId }
        return profile
    }

    public func languageProgress() async throws -> [LanguageProgress] {
        let c = try await content.content(); let p = await store.load()
        let total = c.units.reduce(0) { $0 + $1.lessons.count }
        return p.languages.map { lang in
            let done = p.completedLessons.filter { $0.hasPrefix(lang.rawValue + ".") }.count
            return LanguageProgress(language: lang, label: "\(done)/\(total) bài", value: total == 0 ? 0 : Double(done) / Double(total))
        }
    }

    public func weeklyMinutes() async throws -> [Int] {
        await store.load().weekMinutes(containing: now(), calendar: calendar)
    }

    public func badges() async throws -> [Badge] {
        Self.badges(for: await store.load(), at: now(), calendar: calendar)
    }

    public func yearSummary() async throws -> YearSummary {
        let p = await store.load(); let c = try await content.content(); let date = now()
        let year = calendar.component(.year, from: date)
        let prefix = String(format: "%04d-", year)
        let days = p.activity.filter { $0.key.hasPrefix(prefix) && $0.value.minutes > 0 }
        // Chuỗi dài nhất trong năm
        let keys = Set(days.keys)
        var longest = 0
        for k in keys {
            guard let d = DayKey.date(k, calendar: calendar),
                  let prev = calendar.date(byAdding: .day, value: -1, to: d), !keys.contains(DayKey.key(for: prev, calendar: calendar)) else { continue }
            var run = 0, cur = d
            while keys.contains(DayKey.key(for: cur, calendar: calendar)) { run += 1; cur = calendar.date(byAdding: .day, value: 1, to: cur) ?? cur }
            longest = max(longest, run)
        }
        let top = p.cards.max { ($0.value.reps + $0.value.lapses) < ($1.value.reps + $1.value.lapses) }.flatMap { c.entry($0.key) }
        return YearSummary(year: year, name: p.name, wordsLearned: p.cards.count, minutes: days.values.reduce(0) { $0 + $1.minutes },
                           lessons: days.values.reduce(0) { $0 + $1.lessons }, activeDays: days.count, longestStreak: longest,
                           topWord: top.map { word($0, p) })
    }

    /// Bảng xếp hạng cần máy chủ (giai đoạn 2). Tạm thời chỉ hiện chính người học với XP tuần này.
    public func leaderboard() async throws -> [LeaderboardEntry] {
        let p = await store.load()
        var cal = calendar; cal.firstWeekday = 2
        let start = cal.dateInterval(of: .weekOfYear, for: now())?.start ?? now()
        let weekXP = (0..<7).reduce(0) { sum, i in
            let d = cal.date(byAdding: .day, value: i, to: start) ?? start
            return sum + (p.activity[DayKey.key(for: d, calendar: cal)]?.xp ?? 0)
        }
        return [LeaderboardEntry(rank: 1, name: p.name, xp: weekXP, isMe: true)]
    }

    static func referralCode(for p: LearnerProgress) -> String {
        var h: UInt32 = 2166136261
        for b in (p.email.isEmpty ? p.name : p.email).utf8 { h = (h ^ UInt32(b)) &* 16777619 }
        return "TN" + String(h % 1_000_000, radix: 36).uppercased()
    }

    /// Huy hiệu tính từ tiến độ thật
    static func badges(for p: LearnerProgress, at date: Date, calendar: Calendar) -> [Badge] {
        let streak = p.streak(at: date, calendar: calendar)
        let learned = p.cards.count
        let langs = Set(p.completedLessons.compactMap { $0.split(separator: ".").first.map(String.init) }).count
        func b(_ id: String, _ title: String, _ detail: String, _ icon: String, _ ok: Bool) -> Badge {
            Badge(id: id, title: title, detail: detail, icon: icon, unlocked: ok)
        }
        return [
            b("first-lesson", "Bước đầu tiên", "Hoàn thành bài học đầu tiên", "flag", !p.completedLessons.isEmpty),
            b("streak-3", "Lửa nhỏ", "Học 3 ngày liên tiếp", "flame", streak >= 3),
            b("streak-7", "Một tuần bền bỉ", "Học 7 ngày liên tiếp", "flame", streak >= 7),
            b("streak-30", "Tháng kiên trì", "Học 30 ngày liên tiếp", "flame", streak >= 30),
            b("words-50", "50 từ đầu tiên", "Học 50 từ", "book", learned >= 50),
            b("words-200", "Kho từ 200", "Học 200 từ", "book", learned >= 200),
            b("xp-500", "500 XP", "Đạt tổng 500 XP", "star", p.totalXP >= 500),
            b("trilingual", "Tam ngữ", "Học bài ở cả 3 ngôn ngữ", "globe", langs >= 3),
            b("master-20", "Nhớ lâu", "20 từ đạt mức thuộc lòng", "brain", p.masteredCount >= 20),
        ]
    }
}

// MARK: - ContentRepository

extension LocalRepository: ContentRepository {
    public func articles(language: Language?) async throws -> [Article] {
        let all = try await content.content().articles
        guard let language else { return all }
        return all.filter { $0.language == language }
    }

    public func article(id: String) async throws -> Article {
        guard let a = try await content.content().articles.first(where: { $0.id == id }) else { throw DomainError.notFound }
        return a
    }

    public func games() async throws -> [GameInfo] { GameCatalog.all }

    public func gameWords(count: Int) async throws -> [Word] {
        let c = try await content.content(); let p = await store.load()
        var rng = SystemRandomNumberGenerator()
        let usable = c.entries.filter { !$0.word.english.isEmpty && !$0.word.japanese.isEmpty && !$0.word.chinese.isEmpty }
        let seen = usable.filter { p.cards[$0.id] != nil }.shuffled(using: &rng)
        let fresh = usable.filter { p.cards[$0.id] == nil }.shuffled(using: &rng)
        // Người mới: lấy từ các bài đầu khoá trước
        let firstUnits = Set(c.units.prefix(2).flatMap { $0.lessons.flatMap { $0 } })
        let ordered = seen + fresh.filter { firstUnits.contains($0.id) } + fresh.filter { !firstUnits.contains($0.id) }
        // Không lấy hai từ trùng nghĩa trong cùng một ván
        var picked: [VocabularyEntry] = []
        for e in ordered where !picked.contains(where: { $0.word.vietnamese == e.word.vietnamese }) {
            picked.append(e); if picked.count == count { break }
        }
        return picked.map { word($0, p) }
    }

    public func trapPairs() async throws -> [TrapPair] { try await content.content().traps ?? [] }

    public func recordTrap(id: String, correct: Bool) async throws {
        guard !correct else { return }
        try await store.update { p in var m = p.mixups ?? [:]; m[id, default: 0] += 1; p.mixups = m }
    }

    public func mixups() async throws -> [MixupEntry] {
        let traps = try await content.content().traps ?? []
        let counts = await store.load().mixups ?? [:]
        return traps.compactMap { t in counts[t.id].map { MixupEntry(pair: t, misses: $0) } }.sorted { $0.misses > $1.misses }
    }

    public func offlineInfo() async throws -> OfflineContentInfo {
        let c = try await content.content()
        let bytes = (try? JSONEncoder().encode(c).count) ?? 0
        return OfflineContentInfo(version: c.version, words: c.entries.count, units: c.units.count,
                                  lessons: c.units.reduce(0) { $0 + $1.lessons.count }, articles: c.articles.count, bytes: bytes)
    }

    public func hanzi() async throws -> [HanziInfo] {
        let c = try await content.content(); let p = await store.load()
        return HanziInfo.build(from: c.entries, learned: Set(p.cards.keys))
    }

    /// Trò chơi hằng ngày: sinh từ các từ người học đã gặp (hoặc từ đầu khoá học nếu mới bắt đầu)
    public func dailyGames() async throws -> [DailyGame] {
        let c = try await content.content(); let p = await store.load()
        let key = DayKey.key(for: now(), calendar: calendar)
        var rng = SeededGenerator(string: "daily." + key)
        let unitTitle = c.units.first { u in u.lessons.flatMap { $0 }.contains { p.cards[$0] != nil } }?.title ?? c.units.first?.title ?? ""
        let source = p.cards.isEmpty ? "Từ bài học đầu tiên" : "Từ bộ \(unitTitle) bạn đang học"
        let kinds: [(GameInfo.Kind, String)] = [(.connect, "Nối dây"), (.triple, "Ghép bộ ba"), (.trap, "Cặp bẫy"), (.rain, "Mưa chữ")]
        return kinds.shuffled(using: &rng).enumerated().map { i, k in
            DailyGame(id: "\(key).\(i)", kind: k.0, title: "\(k.1): 8 từ \(unitTitle.lowercased())", source: source)
        }
    }
}

/// Danh sách trò chơi có trong app
public enum GameCatalog {
    public static let all: [GameInfo] = [
        .init(id: "g1", kind: .triple, title: "Ghép bộ ba", tag: "Đọc · 3 thứ tiếng"),
        .init(id: "g2", kind: .connect, title: "Nối dây tam ngữ", tag: "Đọc · MỚI", isNew: true),
        .init(id: "g3", kind: .trap, title: "Cặp bẫy Nhật–Trung", tag: "Đọc · MỚI", isNew: true),
        .init(id: "g4", kind: .rain, title: "Mưa chữ", tag: "Tốc độ · MỚI", isNew: true),
    ]
}

// MARK: - Nhắc học

extension LocalRepository: ReminderRepository {
    public func reminderSettings() async -> [ReminderSetting] {
        if let saved = await store.load().reminders { return ReminderSetting.normalized(saved) }
        return ReminderSetting.normalized(await reminderConfigSource().defaults)
    }

    public func saveReminderSettings(_ settings: [ReminderSetting]) async throws {
        let at = now()
        try await store.update { p in p.reminders = settings; p.remindersUpdatedAt = at }
    }

    public func reminderConfig() async -> ReminderConfig { await reminderConfigSource() }

    public func reminderContext() async -> ReminderContext {
        let p = await store.load(); let date = now()
        let language = p.languages.first ?? .english
        let next = try? await courseMap(for: language).first { $0.state == .current }
        // Từ để giới thiệu: chưa học trước, xáo theo ngày để mỗi ngày khác nhau
        var words: [Word] = []
        if let c = try? await content.content() {
            var rng = SeededGenerator(string: DayKey.key(for: date, calendar: calendar))
            let fresh = c.entries.filter { p.cards[$0.id] == nil }.shuffled(using: &rng)
            let seen = c.entries.filter { p.cards[$0.id] != nil }.shuffled(using: &rng)
            words = (fresh + seen).prefix(60).map { word($0, p) }
        }
        return ReminderContext(now: date, calendar: calendar, dailyGoalMinutes: p.dailyGoalMinutes,
                               minutesToday: p.minutes(on: date, calendar: calendar), streak: p.streak(at: date, calendar: calendar),
                               nextLessonTitle: next.map { $0.title.isEmpty ? $0.unitTitle : $0.title },
                               dueDates: p.cards.values.map(\.due), words: words, language: language)
    }
}
