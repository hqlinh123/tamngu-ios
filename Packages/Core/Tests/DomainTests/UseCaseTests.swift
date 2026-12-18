import XCTest
@testable import Domain
import MockData

/// Test tầng Domain bằng repository giả lập — không cần mạng, không cần giao diện.
final class UseCaseTests: XCTestCase {
    private let repo = MockRepository()

    func testSignInRejectsInvalidEmail() async {
        do {
            _ = try await SignInUseCase(auth: repo).execute(email: "abc", password: "12345678")
            XCTFail("Phải báo lỗi email")
        } catch {
            XCTAssertEqual(error as? DomainError, .invalidEmail)
        }
    }

    func testSignUpRequiresTerms() async {
        do {
            _ = try await SignUpUseCase(auth: repo).execute(name: "Linh", email: "linh@tamngu.vn", password: "Matkhau123",
                                                            dailyGoal: 20, acceptedTerms: false)
            XCTFail("Phải yêu cầu đồng ý điều khoản")
        } catch {
            XCTAssertEqual(error as? DomainError, .termsNotAccepted)
        }
    }

    func testPasswordStrength() {
        XCTAssertEqual(CredentialValidator.strength(of: "abc"), 0)
        XCTAssertEqual(CredentialValidator.strength(of: "abcdefgh"), 1)
        XCTAssertEqual(CredentialValidator.strength(of: "Abcdefg1"), 3)
    }

    func testReviewIntervalsGrow() {
        XCTAssertEqual(ReviewGrade.again.nextInterval(previous: 86_400), 60)
        XCTAssertEqual(ReviewGrade.good.nextInterval(previous: 86_400), 86_400 * 2.5)
        XCTAssertGreaterThan(ReviewGrade.easy.nextInterval(previous: 0), ReviewGrade.good.nextInterval(previous: 0))
    }

    func testSearchIgnoresBlankQuery() async throws {
        let results = try await SearchWordsUseCase(vocabulary: repo).execute("   ")
        XCTAssertTrue(results.isEmpty)
    }

    func testSearchMatchesVietnamese() async throws {
        let results = try await SearchWordsUseCase(vocabulary: repo).execute("ga")
        XCTAssertTrue(results.contains { $0.id == "station" })
    }

    func testAIQuotaBlocksWhenNoTurnsLeft() async {
        let quota = CheckAIQuotaUseCase(ai: repo, purchases: MockPurchaseService())
        do {
            try await quota.ensureAvailable()
            XCTFail("Mock trả về 0 lượt nên phải báo hết lượt")
        } catch {
            XCTAssertEqual(error as? DomainError, .aiLimitReached)
        }
    }

    func testLessonMinutesAreCapped() {
        let lesson = Lesson(id: "en.x.1", unit: 1, unitTitle: "U", title: "T", index: 1, total: 2, minutes: 6, language: .english, state: .current)
        let ex = (0..<8).map { Exercise(id: "\($0)", kind: .chooseMeaning, language: .english, wordID: "w", prompt: "p", answer: "a") }
        let session = LessonSession(lesson: lesson, exercises: ex, words: [])
        let start = Date(timeIntervalSince1970: 0)
        XCTAssertEqual(FinishLessonUseCase.minutes(session: session, startedAt: start, now: start.addingTimeInterval(20)), 1)
        XCTAssertEqual(FinishLessonUseCase.minutes(session: session, startedAt: start, now: start.addingTimeInterval(5 * 60)), 5)
        XCTAssertEqual(FinishLessonUseCase.minutes(session: session, startedAt: start, now: start.addingTimeInterval(45 * 60)), 10)
    }
}
