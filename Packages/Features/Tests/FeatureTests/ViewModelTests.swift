import XCTest
import PresentationKit
import MockData
@testable import Auth
@testable import Learning
@testable import Vocabulary
@testable import Profile
@testable import Payments
@testable import Home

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

    func testRemindersAreSavedAndPreviewUsesRealContent() async {
        let repo = InMemoryReminderRepository()
        let mock = UseCases.mock
        let useCases = UseCases(auth: mock.auth, user: mock.user, learning: mock.learning, vocabulary: mock.vocabulary, content: mock.content,
                                ai: mock.ai, tutors: mock.tutors, billing: mock.billing, preferences: mock.preferences, purchases: mock.purchases,
                                reminders: mock.reminders, speech: mock.speech, recognizer: mock.recognizer, reminderData: repo)
        let vm = useCases.makeRemindersViewModel()
        await vm.load()
        XCTAssertEqual(vm.preview?.title, "Đến giờ học rồi!")
        XCTAssertTrue(vm.preview?.body.contains("Đặt phòng khách sạn") == true)
        let six = Calendar.current.date(bySettingHour: 6, minute: 45, second: 0, of: .now)!
        vm.setTime(.mainStudy, six)
        vm.set(.streakGuard, isOn: false)
        vm.toggleDay(7)
        await vm.flush()
        let saved = await repo.reminderSettings()
        XCTAssertEqual(saved.first { $0.kind == .mainStudy }?.hour, 6)
        XCTAssertEqual(saved.first { $0.kind == .mainStudy }?.minute, 45)
        XCTAssertEqual(saved.first { $0.kind == .mainStudy }?.weekdays.contains(7), true)
        XCTAssertEqual(saved.first { $0.kind == .streakGuard }?.isOn, false)
        // Mở lại màn: đọc đúng bản đã lưu
        let again = useCases.makeRemindersViewModel()
        await again.load()
        XCTAssertTrue(again.subtitle(.mainStudy).hasPrefix("06:45"))
    }

    /// Bài nói: "Kiểm tra" bấm được cả khi đang ghi âm; không nghe được gì thì báo, không khoá nút mãi
    func speakingVM(_ heard: String) async -> LessonViewModel? {
        let mock = UseCases.mock
        let useCases = UseCases(auth: mock.auth, user: mock.user, learning: mock.learning, vocabulary: mock.vocabulary, content: mock.content,
                                ai: mock.ai, tutors: mock.tutors, billing: mock.billing, preferences: mock.preferences, purchases: mock.purchases,
                                reminders: mock.reminders, speech: mock.speech, recognizer: MockSpeechRecognizer(text: heard))
        let vm = useCases.makeLessonViewModel(lessonID: "ja.travel.1")
        await vm.load()
        while let e = vm.exercise, e.kind != .speaking, vm.phase != .finished { vm.skip(); await vm.next() }
        return vm.exercise?.kind == .speaking ? vm : nil
    }

    func testSpeakingCheckWhileListeningAndHeardNothing() async throws {
        guard let vm = await speakingVM("") else { throw XCTSkip("Bài mẫu không có dạng luyện nói") }
        XCTAssertFalse(vm.canCheck)
        await vm.toggleListening()
        XCTAssertTrue(vm.listening)
        XCTAssertTrue(vm.canCheck, "Đang ghi âm vẫn bấm Kiểm tra được")
        await vm.submit()
        XCTAssertFalse(vm.listening)
        XCTAssertTrue(vm.heardNothing)
        XCTAssertEqual(vm.phase, .answering, "Không nghe được gì thì không chấm sai")

        guard let ok = await speakingVM("__ANSWER__") else { return }
        let answer = ok.exercise!.answer
        let vm2 = await speakingVM(answer)!
        await vm2.toggleListening()
        await vm2.submit()
        XCTAssertEqual(vm2.phase, .checked(correct: true))
    }
}
