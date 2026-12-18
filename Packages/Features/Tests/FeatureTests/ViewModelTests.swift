import XCTest
import PresentationKit
@testable import Auth
@testable import Learning
@testable import Vocabulary

/// Test ViewModel với UseCase chạy trên dữ liệu mẫu (`UseCases.preview`)
@MainActor
final class ViewModelTests: XCTestCase {
    func testSentenceBuild() {
        let vm = UseCases.preview.makeSentenceBuildViewModel()
        vm.add("予約"); vm.add("したいです")
        XCTAssertTrue(vm.isCorrect)
        vm.remove("予約")
        XCTAssertFalse(vm.isCorrect)
    }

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
}
