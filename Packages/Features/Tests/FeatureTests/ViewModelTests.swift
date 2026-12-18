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
}
