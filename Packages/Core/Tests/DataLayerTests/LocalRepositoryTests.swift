import XCTest
import Domain
@testable import DataLayer

/// Test các repository chạy trên dữ liệu thật (nội dung đóng gói + tiến độ trong bộ nhớ)
final class LocalRepositoryTests: XCTestCase {
    private let t0 = Date(timeIntervalSince1970: 1_766_000_000)
    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh")!; return c
    }()

    private func makeRepo(_ store: ProgressStore = InMemoryProgressStore(), at date: Date? = nil) -> LocalRepository {
        let d = date ?? t0
        return LocalRepository(content: BundledContentSource(), store: store, now: { d }, calendar: calendar)
    }

    // MARK: Nội dung

    func testBundledContentIsValid() async throws {
        let c = try await BundledContentSource().content()
        XCTAssertGreaterThanOrEqual(c.entries.count, 48)
        XCTAssertEqual(Set(c.entries.map(\.id)).count, c.entries.count, "Id từ bị trùng")
        for e in c.entries {
            for lang in Language.allCases {
                let s = try XCTUnwrap(e.sentences[lang], "\(e.id) thiếu câu \(lang)")
                let joined = lang == .english ? s.tokens.joined(separator: " ") : s.tokens.joined()
                XCTAssertEqual(joined, s.text, "\(e.id) \(lang)")
            }
        }
        for u in c.units { for id in u.lessons.flatMap({ $0 }) { XCTAssertNotNil(c.entry(id), "Bài \(u.id) có từ lạ \(id)") } }
        XCTAssertEqual(Set(c.articles.map(\.language)), Set(Language.allCases))
    }

    // MARK: Lộ trình & bài học

    func testFirstLessonIsCurrentAndRestLocked() async throws {
        let map = try await makeRepo().courseMap(for: .english)
        XCTAssertEqual(map.first?.state, .current)
        XCTAssertTrue(map.dropFirst().allSatisfy { $0.state == .locked })
        XCTAssertEqual(map.first?.id, "en.greetings.1")
    }

    func testSessionHasExercisesForAllKinds() async throws {
        let s = try await makeRepo().session(lessonID: "en.greetings.1")
        XCTAssertEqual(s.words.count, 4)
        let kinds = Set(s.exercises.map(\.kind))
        XCTAssertTrue(kinds.isSuperset(of: [.chooseMeaning, .sentenceBuild, .dictation, .speaking]), "\(kinds)")
    }

    func testJapaneseAndChineseSessions() async throws {
        let repo = makeRepo()
        for id in ["ja.travel.1", "zh.food.2"] {
            let s = try await repo.session(lessonID: id)
            XCTAssertGreaterThanOrEqual(s.exercises.count, 8, id)
            XCTAssertFalse(s.exercises.contains { $0.kind == .dictation }, "Chỉ tiếng Anh có bài nghe chép")
        }
    }

    func testUnknownLessonThrows() async {
        do { _ = try await makeRepo().session(lessonID: "en.unknown.1"); XCTFail() }
        catch { XCTAssertEqual(error as? DomainError, .notFound) }
    }

    func testCompletingLessonUpdatesProgress() async throws {
        let store = InMemoryProgressStore()
        let repo = makeRepo(store)
        let s = try await repo.session(lessonID: "en.greetings.1")
        let result = try await repo.complete(session: s, correct: s.exercises.count, minutes: 6)

        XCTAssertEqual(result.accuracy, 1)
        XCTAssertEqual(result.xp, ExerciseGrader.xp(correct: s.exercises.count, total: s.exercises.count))
        XCTAssertEqual(result.newWords, 4)
        XCTAssertEqual(result.streak, 1)

        let p = await store.load()
        XCTAssertTrue(p.completedLessons.contains("en.greetings.1"))
        XCTAssertEqual(p.cards.count, 4)
        XCTAssertEqual(p.minutes(on: t0, calendar: calendar), 6)

        let map = try await repo.courseMap(for: .english)
        XCTAssertEqual(map[0].state, .done)
        XCTAssertEqual(map[1].state, .current)
        let profile = try await repo.profile()
        XCTAssertEqual(profile.todayMinutes, 6)
        XCTAssertEqual(profile.streakDays, 1)
    }

    func testRepeatingLessonDoesNotDuplicateNewWords() async throws {
        let repo = makeRepo()
        let s = try await repo.session(lessonID: "en.greetings.1")
        _ = try await repo.complete(session: s, correct: 5, minutes: 3)
        let again = try await repo.complete(session: s, correct: 5, minutes: 3)
        XCTAssertEqual(again.newWords, 0)
    }

    // MARK: Ôn tập

    func testLearnedWordsBecomeDueNextDay() async throws {
        let store = InMemoryProgressStore()
        let repo = makeRepo(store)
        let s = try await repo.session(lessonID: "en.greetings.1")
        _ = try await repo.complete(session: s, correct: s.exercises.count, minutes: 5)
        let dueToday = try await repo.dueCards()
        XCTAssertTrue(dueToday.isEmpty)
        let tomorrow = makeRepo(store, at: t0.addingTimeInterval(86_400 + 60))
        let due = try await tomorrow.dueCards()
        XCTAssertEqual(due.count, 4)
        try await tomorrow.grade(due[0], .good)
        let remaining = try await tomorrow.dueCards()
        XCTAssertEqual(remaining.count, 3)
    }

    // MARK: Từ vựng

    func testSearchIgnoresVietnameseDiacritics() async throws {
        let repo = makeRepo()
        let byVi = try await repo.search("nha ga")
        XCTAssertEqual(byVi.first?.id, "station")
        let byPinyin = try await repo.search("chezhan")
        XCTAssertEqual(byPinyin.first?.id, "station")
        let byKanji = try await repo.search("駅")
        XCTAssertEqual(byKanji.first?.id, "station")
        let none = try await repo.search("   ")
        XCTAssertTrue(none.isEmpty)
    }

    func testSaveWordAppearsFirstInNotebook() async throws {
        let repo = makeRepo()
        let w = try await repo.word(id: "coffee")
        try await repo.save(w)
        try await repo.save(w)
        let saved = try await repo.savedWords()
        XCTAssertEqual(saved.map(\.id), ["coffee"])
    }

    func testWordOfTheDayIsStableWithinADay() async throws {
        let a = try await makeRepo().wordOfTheDay()
        let b = try await makeRepo(at: t0.addingTimeInterval(3_600)).wordOfTheDay()
        XCTAssertEqual(a.id, b.id)
    }

    func testDecksReflectProgress() async throws {
        let repo = makeRepo()
        let s = try await repo.session(lessonID: "en.greetings.1")
        _ = try await repo.complete(session: s, correct: 8, minutes: 4)
        let decks = try await repo.decks()
        XCTAssertEqual(decks.first?.id, "greetings")
        XCTAssertEqual(decks.first?.progress ?? 0, 0.5, accuracy: 0.001)
    }

    // MARK: Huy hiệu, trò chơi

    func testFirstLessonBadgeUnlocks() async throws {
        let repo = makeRepo()
        let before = try await repo.badges()
        XCTAssertFalse(before.first { $0.id == "first-lesson" }!.unlocked)
        let s = try await repo.session(lessonID: "en.greetings.1")
        _ = try await repo.complete(session: s, correct: 1, minutes: 1)
        let after = try await repo.badges()
        XCTAssertTrue(after.first { $0.id == "first-lesson" }!.unlocked)
    }

    func testDailyGamesChangeByDayButStableWithinDay() async throws {
        let a = try await makeRepo().dailyGames()
        let b = try await makeRepo(at: t0.addingTimeInterval(60)).dailyGames()
        XCTAssertEqual(a.map(\.id), b.map(\.id))
        XCTAssertEqual(a.count, 4)
    }

    // MARK: Lưu file

    func testFileStoreRoundTrip() async throws {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString).appending(path: "progress.json")
        let store = FileProgressStore(url: url)
        try await store.update { p in p.name = "Linh"; p.totalXP = 42 }
        let reloaded = await FileProgressStore(url: url).load()
        XCTAssertEqual(reloaded.name, "Linh")
        XCTAssertEqual(reloaded.totalXP, 42)
    }
}
