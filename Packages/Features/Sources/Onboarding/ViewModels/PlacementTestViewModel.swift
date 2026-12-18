import Foundation
import Observation
import PresentationKit

/// Bài kiểm tra trình độ tự điều chỉnh độ khó: đúng → khó hơn, sai → dễ hơn (IRT rút gọn)
@MainActor @Observable
public final class PlacementTestViewModel {
    public let levels = ["N5", "N4", "N3", "N2", "N1"]
    public let options = ["見ました", "見ます", "見て", "見る"]
    private let correctAnswer = "見ました"
    public private(set) var questionIndex = 6
    public private(set) var estimate = 1           // 0 = N5 … 4 = N1
    public var choice: String? = "見ました"

    public func check() {
        estimate = min(levels.count - 1, max(0, estimate + (choice == correctAnswer ? 1 : -1)))
        questionIndex += 1
    }

    public func skip() {
        choice = nil
        check()
    }
}
