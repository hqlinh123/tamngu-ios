import XCTest
@testable import Domain

/// Test logic học: thuật toán ôn tập, chuỗi ngày, sinh và chấm bài tập
final class LearningLogicTests: XCTestCase {
    private let day: TimeInterval = 86_400
    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh")!; return c
    }()
    private let t0 = Date(timeIntervalSince1970: 1_766_000_000)

    // MARK: SM-2

    func testCardIntervalsGrowWithGoodAnswers() {
        var card = CardState.new(at: t0)
        card = card.reviewed(.good, at: t0)
        XCTAssertEqual(card.interval, day)
        card = card.reviewed(.good, at: t0)
        XCTAssertEqual(card.interval, 3 * day)
        let third = card.reviewed(.good, at: t0)
        XCTAssertEqual(third.interval, 3 * day * 2.5, accuracy: 1)
        XCTAssertEqual(third.due, t0.addingTimeInterval(third.interval))
    }

    func testForgettingResetsCard() {
        var card = CardState.new(at: t0).reviewed(.good, at: t0).reviewed(.good, at: t0)
        card = card.reviewed(.again, at: t0)
        XCTAssertEqual(card.reps, 0)
        XCTAssertEqual(card.lapses, 1)
        XCTAssertEqual(card.interval, 60)
        XCTAssertEqual(card.ease, 2.3, accuracy: 0.001)
        XCTAssertEqual(card.mastery, .new)
    }

    func testEaseNeverDropsBelowMinimum() {
        var card = CardState.new(at: t0)
        for _ in 0..<20 { card = card.reviewed(.again, at: t0) }
        XCTAssertEqual(card.ease, 1.3, accuracy: 0.001)
    }

    func testMasteredAfterLongInterval() {
        var card = CardState.new(at: t0)
        for _ in 0..<5 { card = card.reviewed(.easy, at: t0) }
        XCTAssertEqual(card.mastery, .mastered)
    }

    // MARK: Chuỗi ngày & phút học

    func testStreakCountsConsecutiveDays() {
        var p = LearnerProgress()
        for i in 0..<5 { p.record(minutes: 10, xp: 5, at: t0.addingTimeInterval(-Double(i) * day), calendar: calendar) }
        XCTAssertEqual(p.streak(at: t0, calendar: calendar), 5)
        XCTAssertEqual(p.totalXP, 25)
    }

    func testStreakKeptUntilEndOfToday() {
        var p = LearnerProgress()
        p.record(minutes: 10, xp: 5, at: t0.addingTimeInterval(-day), calendar: calendar)
        p.record(minutes: 10, xp: 5, at: t0.addingTimeInterval(-2 * day), calendar: calendar)
        XCTAssertEqual(p.streak(at: t0, calendar: calendar), 2, "Hôm nay chưa học vẫn giữ chuỗi tới hôm qua")
    }

    func testStreakBrokenByMissedDay() {
        var p = LearnerProgress()
        p.record(minutes: 10, xp: 5, at: t0, calendar: calendar)
        p.record(minutes: 10, xp: 5, at: t0.addingTimeInterval(-2 * day), calendar: calendar)
        XCTAssertEqual(p.streak(at: t0, calendar: calendar), 1)
    }

    func testWeekMinutesHasSevenDays() {
        var p = LearnerProgress()
        p.record(minutes: 12, xp: 0, at: t0, calendar: calendar)
        let week = p.weekMinutes(containing: t0, calendar: calendar)
        XCTAssertEqual(week.count, 7)
        XCTAssertEqual(week.reduce(0, +), 12)
    }

    func testDueCardsSortedByDueDate() {
        var p = LearnerProgress()
        p.cards["a"] = CardState(due: t0.addingTimeInterval(-10))
        p.cards["b"] = CardState(due: t0.addingTimeInterval(-100))
        p.cards["c"] = CardState(due: t0.addingTimeInterval(100))
        XCTAssertEqual(p.dueCardIDs(at: t0), ["b", "a"])
    }

    // MARK: Sinh bài tập

    private func entry(_ id: String, _ vi: String, _ en: String) -> VocabularyEntry {
        let s = Sentence(text: "I like the \(en).", vietnamese: "Tôi thích \(vi).", tokens: ["I", "like", "the", "\(en)."])
        return VocabularyEntry(word: Word(id: id, vietnamese: vi, english: en, japanese: id, chinese: id), sentences: [.english: s])
    }

    private lazy var pool = [entry("dog", "chó", "dog"), entry("cat", "mèo", "cat"), entry("tea", "trà", "tea"),
                             entry("map", "bản đồ", "map"), entry("bus", "xe buýt", "bus"), entry("sun", "mặt trời", "sun")]

    func testEveryChoiceExerciseContainsItsAnswerOnce() {
        let items = ExerciseGenerator.make(lessonID: "en.t.1", language: .english, lessonWords: Array(pool.prefix(4)), pool: pool)
        XCTAssertFalse(items.isEmpty)
        for e in items where [.chooseMeaning, .chooseWord, .listenChoose, .fillBlank].contains(e.kind) {
            XCTAssertEqual(e.options.filter { $0 == e.answer }.count, 1, "\(e.id)")
            XCTAssertEqual(Set(e.options).count, e.options.count, "Phương án trùng ở \(e.id)")
            XCTAssertGreaterThanOrEqual(e.options.count, 2)
        }
    }

    func testSentenceBuildCanBeSolvedFromOptions() {
        let items = ExerciseGenerator.make(lessonID: "en.t.1", language: .english, lessonWords: Array(pool.prefix(4)), pool: pool)
        let build = try? XCTUnwrap(items.first { $0.kind == .sentenceBuild })
        XCTAssertNotNil(build)
        if let build { XCTAssertTrue(Set(build.answerTokens).isSubset(of: Set(build.options))) }
    }

    func testGeneratorIsDeterministic() {
        let a = ExerciseGenerator.make(lessonID: "en.t.1", language: .english, lessonWords: Array(pool.prefix(4)), pool: pool)
        let b = ExerciseGenerator.make(lessonID: "en.t.1", language: .english, lessonWords: Array(pool.prefix(4)), pool: pool)
        XCTAssertEqual(a, b)
    }

    func testIntroQuestionsComeFirst() {
        let items = ExerciseGenerator.make(lessonID: "en.t.1", language: .english, lessonWords: Array(pool.prefix(4)), pool: pool)
        XCTAssertTrue(items.prefix(4).allSatisfy { $0.kind == .chooseMeaning })
    }

    // MARK: Chấm bài

    func testDictationIgnoresCaseAndPunctuation() {
        let e = Exercise(id: "d", kind: .dictation, language: .english, wordID: "x", prompt: "", answer: "Could you call a taxi for me?")
        XCTAssertTrue(ExerciseGrader.isCorrect(e, response: "could you call a taxi for me"))
        XCTAssertFalse(ExerciseGrader.isCorrect(e, response: "could you call a taxi"))
    }

    func testSpeakingNeedsKeyWords() {
        let e = Exercise(id: "s", kind: .speaking, language: .english, wordID: "w",
                         prompt: "The child is playing in the park.", answer: "The child is playing in the park.")
        // Sai 2 từ chính → chưa đúng dù 6/8 từ trùng
        XCTAssertFalse(ExerciseGrader.isCorrect(e, response: "The dial is playing in the back"))
        XCTAssertEqual(ExerciseGrader.missedWords(e, response: "The dial is playing in the back"), ["child", "park"])
        // Nuốt từ phụ / lệch nhẹ vẫn đúng
        XCTAssertTrue(ExerciseGrader.isCorrect(e, response: "the child is playing in the park"))
        XCTAssertTrue(ExerciseGrader.isCorrect(e, response: "child is playing in the park"))
        XCTAssertTrue(ExerciseGrader.isCorrect(e, response: "The child is playing in the parks"))
    }

    func testSpeakingSimilarity() {
        XCTAssertEqual(ExerciseGrader.similarity("I like the dog", "I like the dog.", language: .english), 1)
        XCTAssertGreaterThanOrEqual(ExerciseGrader.similarity("I like dog", "I like the dog", language: .english), 0.7)
        XCTAssertLessThan(ExerciseGrader.similarity("hello", "I like the dog", language: .english), 0.3)
        XCTAssertGreaterThanOrEqual(ExerciseGrader.similarity("駅はどこですか", "駅はどこですか。", language: .japanese), 0.99)
    }

    func testXP() {
        XCTAssertEqual(ExerciseGrader.xp(correct: 10, total: 10), 25)
        XCTAssertEqual(ExerciseGrader.xp(correct: 7, total: 10), 17)
    }
}
