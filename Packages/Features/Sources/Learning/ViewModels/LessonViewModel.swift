import Foundation
import Observation
import PresentationKit

/// Bài trắc nghiệm chọn nghĩa đúng
@MainActor @Observable
public final class LessonViewModel {
    public let word = "駅"
    public let options = ["Nhà ga", "Sân bay", "Bệnh viện", "Trường học"]
    public let answer = "Nhà ga"
    public private(set) var picked: String?
    public var checked: Bool { picked != nil }
    public var correct: Bool { picked == answer }

    private let speak: SpeakTextUseCase
    public init(speak: SpeakTextUseCase) { self.speak = speak }

    public func pick(_ option: String) {
        guard !checked else { return }
        picked = option
    }

    public func playWord() async { await speak.execute(word, language: .japanese) }
}
