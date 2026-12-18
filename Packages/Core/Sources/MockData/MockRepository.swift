import Foundation
import Domain

/// Hiện thực mẫu cho mọi repository — chạy app ngay không cần backend.
/// Khi có API, AppContainer dùng `Remote…Repository` thay cho struct này (xem AppConfig.useMockData).
public struct MockRepository: AuthRepository, UserRepository, LearningRepository, VocabularyRepository,
                              ContentRepository, AIRepository, TutorRepository, BillingRepository {
    public init() {}
    private func delay() async { try? await Task.sleep(for: .milliseconds(250)) }

    // Auth
    public func signIn(email: String, password: String) async throws -> UserProfile { await delay(); return SampleData.user }
    public func signUp(name: String, email: String, password: String, dailyGoal: Int) async throws -> UserProfile {
        await delay(); var u = SampleData.user; u.name = name; u.email = email; u.dailyGoalMinutes = dailyGoal; return u
    }
    public func sendResetCode(email: String) async throws { await delay() }
    public func resetPassword(email: String, code: String, newPassword: String) async throws { await delay() }
    public func signOut() async {}

    // User
    public func profile() async throws -> UserProfile { SampleData.user }
    public func languageProgress() async throws -> [LanguageProgress] { SampleData.languageProgress }
    public func weeklyMinutes() async throws -> [Int] { SampleData.weeklyMinutes }
    public func badges() async throws -> [Badge] { SampleData.badges }
    public func leaderboard() async throws -> [LeaderboardEntry] { SampleData.leaderboard }
    public func yearSummary() async throws -> YearSummary {
        YearSummary(year: 2026, name: SampleData.user.name, wordsLearned: 420, minutes: 3900, lessons: 160, activeDays: 190, longestStreak: 38, topWord: SampleData.words.first)
    }

    // Learning
    public func currentLesson(for language: Language) async throws -> Lesson { SampleData.currentLesson }
    public func courseMap(for language: Language) async throws -> [Lesson] { SampleData.courseMap }
    public func complete(lessonID: String, accuracy: Double) async throws -> LessonResult {
        LessonResult(xp: 45, accuracy: accuracy, newWords: 8, streak: 13)
    }

    // Vocabulary
    public func session(lessonID: String) async throws -> LessonSession {
        let entries = SampleData.words.prefix(4).map { VocabularyEntry(word: $0, sentences: [:]) }
        let pool = SampleData.words.map { VocabularyEntry(word: $0, sentences: [:]) }
        return LessonSession(lesson: SampleData.currentLesson,
                             exercises: ExerciseGenerator.make(lessonID: lessonID, language: .japanese, lessonWords: Array(entries), pool: pool),
                             words: entries.map(\.word))
    }
    public func placementQuestions(language: Language) async throws -> [PlacementLevel] {
        let s = try await session(lessonID: "preview")
        return [PlacementLevel(unitID: "u1", title: "Chào hỏi", questions: s.exercises.filter { $0.kind == .chooseMeaning })]
    }
    public func applyPlacement(language: Language, unitIndex: Int) async throws {}
    public func complete(session: LessonSession, correct: Int, minutes: Int) async throws -> LessonResult {
        let total = max(1, session.exercises.count)
        return LessonResult(xp: ExerciseGrader.xp(correct: correct, total: total), accuracy: Double(correct) / Double(total),
                            newWords: session.words.count, streak: SampleData.user.streakDays + 1)
    }
    public func wordOfTheDay() async throws -> Word { SampleData.station }
    public func word(id: String) async throws -> Word {
        guard let w = SampleData.words.first(where: { $0.id == id }) else { throw DomainError.notFound }
        return w
    }
    public func savedWords() async throws -> [Word] { Array(SampleData.words.prefix(4)) }
    public func dueCards() async throws -> [Word] { SampleData.words }
    public func decks() async throws -> [Deck] { SampleData.decks }
    public func autoDecks() async throws -> [Deck] { SampleData.autoDecks }
    public func generateDeck(topic: String) async throws -> Deck {
        await delay(); return Deck(id: UUID().uuidString, title: topic, subtitle: "20 từ · AI tạo", wordCount: 20, source: .ai, icon: "sparkles")
    }
    public func search(_ query: String) async throws -> [Word] {
        guard !query.isEmpty else { return [] }
        let q = query.lowercased()
        return SampleData.words.filter { $0.vietnamese.lowercased().contains(q) || $0.english.lowercased().contains(q) || $0.japanese.contains(query) || $0.chinese.contains(query) }
    }
    public func save(_ word: Word) async throws {}
    public func grade(_ word: Word, _ grade: ReviewGrade) async throws {}

    // Content
    public func articles(language: Language?) async throws -> [Article] {
        guard let language else { return SampleData.articles }
        return SampleData.articles.filter { $0.language == language }
    }
    public func article(id: String) async throws -> Article {
        guard let a = SampleData.articles.first(where: { $0.id == id }) ?? SampleData.articles.first else { throw DomainError.notFound }
        return a
    }
    public func games() async throws -> [GameInfo] { SampleData.games }
    public func dailyGames() async throws -> [DailyGame] { SampleData.dailyGames }
    public func gameWords(count: Int) async throws -> [Word] { Array(SampleData.words.prefix(count)) }
    public func recordTrap(id: String, correct: Bool) async throws {}
    public func mixups() async throws -> [MixupEntry] { try await trapPairs().prefix(2).map { MixupEntry(pair: $0, misses: 2) } }
    public func offlineInfo() async throws -> OfflineContentInfo { OfflineContentInfo(version: 3, words: 48, units: 6, lessons: 12, articles: 3, bytes: 96_000) }
    public func hanzi() async throws -> [HanziInfo] { HanziInfo.build(from: SampleData.words.map { VocabularyEntry(word: $0, sentences: [:]) }) }
    public func trapPairs() async throws -> [TrapPair] {
        [TrapPair(id: "tegami", japanese: "手紙", japaneseReading: "てがみ", japaneseMeaning: "lá thư", chinese: "手纸", chineseReading: "shǒuzhǐ", chineseMeaning: "giấy vệ sinh"),
         TrapPair(id: "benkyo", japanese: "勉強", japaneseReading: "べんきょう", japaneseMeaning: "học tập", chinese: "勉强", chineseReading: "miǎnqiǎng", chineseMeaning: "miễn cưỡng"),
         TrapPair(id: "kisha", japanese: "汽車", japaneseReading: "きしゃ", japaneseMeaning: "tàu hoả", chinese: "汽车", chineseReading: "qìchē", chineseMeaning: "ô tô")]
    }

    // AI
    public func remainingFreeTurns() async throws -> Int? { 0 }
    public func roleplayReply(history: [ChatMessage], language: Language, scenario: String?) async throws -> [ChatMessage] {
        await delay(); return [ChatMessage(role: .assistant, text: "かしこまりました。少々お待ちください。", translation: "Vâng ạ. Xin chờ một chút.")]
    }
    public func tutorAnswer(question: String, imageData: Data?) async throws -> ChatMessage {
        await delay(); return ChatMessage(role: .assistant, text: "了 nói việc đã xong ở một lúc cụ thể. 过 nói về trải nghiệm từng có.")
    }

    // Tutors (thanh toán ngoài Apple — dịch vụ người dạy người)
    public func tutors(language: Language?) async throws -> [Tutor] {
        guard let language else { return SampleData.tutors }
        return SampleData.tutors.filter { $0.language == language }
    }
    public func tutor(id: String) async throws -> Tutor {
        guard let t = SampleData.tutors.first(where: { $0.id == id }) ?? SampleData.tutors.first else { throw DomainError.notFound }
        return t
    }
    public func slots(tutorID: String, day: Date) async throws -> [(time: String, available: Bool)] {
        [("18:00", false), ("19:00", true), ("20:00", true), ("20:30", true), ("21:00", false), ("21:30", true)]
    }
    public func createBookingPayment(tutorID: String, day: Date, time: String, method: LocalPaymentMethod) async throws -> URL {
        // Backend tạo đơn MoMo/ZaloPay/VNPay và trả về deeplink hoặc trang thanh toán
        URL(string: "https://tamngu.vn/pay/demo")!
    }

    // Billing
    public func history() async throws -> [PaymentRecord] { SampleData.payments }
    public func catalog() async -> PremiumCatalog { .fallback }
}
