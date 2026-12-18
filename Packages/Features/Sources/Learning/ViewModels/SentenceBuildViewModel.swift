import Foundation
import Observation
import PresentationKit

/// Sắp xếp các mảnh từ thành câu đúng
@MainActor @Observable
public final class SentenceBuildViewModel {
    public let bank = ["私は", "予約", "食べ", "部屋を", "したいです", "ホテル"]
    public let solution = ["私は", "部屋を", "予約", "したいです"]
    public private(set) var answer: [String] = ["私は", "部屋を"]
    public var isCorrect: Bool { answer == solution }

    public func add(_ word: String) { if !answer.contains(word) { answer.append(word) } }
    public func remove(_ word: String) { answer.removeAll { $0 == word } }
}
