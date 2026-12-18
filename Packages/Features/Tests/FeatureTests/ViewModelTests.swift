import XCTest
import PresentationKit
import MockData
@testable import Auth
@testable import Learning
@testable import Vocabulary
@testable import Profile
@testable import Payments

/// Test ViewModel với UseCase chạy trên dữ liệu mẫu (`UseCases.preview`)
@MainActor
final class ViewModelTests: XCTestCase {
    func testLoginShowsErrorForInvalidEmail() async {
        let vm = UseCases.preview.makeLoginViewModel()
        vm.email = "khong-phai-email"
        vm.password = "12345678"
        let ok = await vm.signIn()
        XCTAssertFalse(ok)
        XCTAssertEqual(vm.errorMessage, "Email chưa đúng định dạng.")
    }

    func testSignupStrength() {
        let vm = UseCases.preview.makeSignupViewModel()
        vm.password = "Abcdefg1"
        XCTAssertEqual(vm.strength, 3)
    }

    func testReviewAdvancesAfterGrading() async {
        let vm = UseCases.preview.makeReviewViewModel()
        await vm.load()
        let first = vm.word
        await vm.grade(.good)
        XCTAssertNotEqual(vm.word, first)
    }

    func testSearchFindsStation() async {
        let vm = UseCases.preview.makeSearchResultsViewModel(query: "ga")
        await vm.search()
        XCTAssertTrue(vm.results.contains { $0.id == "station" })
    }

    // MARK: Bài học

    func testLessonFlowAllCorrect() async {
        let vm = UseCases.preview.makeLessonViewModel(lessonID: "ja.travel.1")
        await vm.load()
        XCTAssertEqual(vm.phase, .answering)
        XCTAssertGreaterThan(vm.total, 0)
        while let e = vm.exercise, vm.phase != .finished {
            vm.select(e.answer)
            XCTAssertTrue(vm.canCheck)
            vm.check()
            XCTAssertEqual(vm.phase, .checked(correct: true), e.id)
            await vm.next()
        }
        XCTAssertEqual(vm.phase, .finished)
        XCTAssertEqual(vm.result?.accuracy, 1)
        XCTAssertEqual(vm.correctCount, vm.total)
    }

    func testLessonWrongAnswerShowsCorrectAnswer() async {
        let vm = UseCases.preview.makeLessonViewModel(lessonID: "ja.travel.1")
        await vm.load()
        guard let e = vm.exercise, let wrong = e.options.first(where: { $0 != e.answer }) else { return XCTFail() }
        vm.select(wrong)
        vm.check()
        XCTAssertEqual(vm.phase, .checked(correct: false))
        XCTAssertEqual(vm.correctAnswerText, e.answer)
        XCTAssertEqual(vm.correctCount, 0)
    }

    func testCannotCheckWithoutAnswer() async {
        let vm = UseCases.preview.makeLessonViewModel(lessonID: "ja.travel.1")
        await vm.load()
        XCTAssertFalse(vm.canCheck)
        vm.check()
        XCTAssertEqual(vm.phase, .answering)
    }

    /// Không có micro (simulator) → báo lỗi trên màn hình, không crash, không nhầm thành "chưa cấp quyền"
    func testMicrophoneUnavailableShowsMessage() async {
        struct NoMic: SpeechRecognitionService {
            func requestAuthorization() async -> Bool { true }
            func start(language: Language, onPartial: @escaping @Sendable (String) -> Void) async throws { throw SpeechRecognitionError.noMicrophone }
            func stop() async -> String { "" }
        }
        let repo = MockRepository()
        let useCases = UseCases(auth: repo, user: repo, learning: repo, vocabulary: repo, content: repo, ai: repo,
                                tutors: repo, billing: repo, preferences: InMemoryPreferencesRepository(),
                                purchases: MockPurchaseService(), reminders: MockReminderScheduler(), speech: MockSpeech(), recognizer: NoMic())
        let vm = useCases.makeLessonViewModel(lessonID: "ja.travel.1")
        await vm.load()
        await vm.toggleListening()
        XCTAssertFalse(vm.listening)
        XCTAssertFalse(vm.micDenied)
        XCTAssertEqual(vm.micError?.contains("micro"), true)
    }

    func testPremiumScreenUsesCMSBenefitsAndTrialButton() async {
        let vm = UseCases.preview.makePremiumViewModel()
        await vm.load()
        XCTAssertEqual(vm.benefits, PremiumCatalog.fallback.benefits)
        XCTAssertEqual(vm.selected, "vn.tamngu.premium.yearly")
        XCTAssertEqual(vm.buttonTitle, "Dùng thử miễn phí 7 ngày")
        vm.selected = "vn.tamngu.premium.monthly"
        XCTAssertTrue(vm.buttonTitle.hasPrefix("Mua gói theo tháng"))
    }

    func testMyPlanShowsFreePlanWhenNotPremium() async {
        let vm = UseCases.preview.makeMyPlanViewModel()
        await vm.load()
        if vm.isPremium {
            XCTAssertTrue(vm.planTitle.hasPrefix("Premium"))
        } else {
            XCTAssertEqual(vm.planTitle, "Gói miễn phí")
        }
        XCTAssertFalse(vm.records.isEmpty)
    }
}
