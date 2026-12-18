import Foundation
import Observation
import PresentationKit

/// Điền vào chỗ trống (tiếng Trung)
@MainActor @Observable
public final class FillBlankViewModel {
    /// (chữ Hán, pinyin)
    public let options: [(String, String)] = [("要", "yào"), ("了", "le"), ("过", "guo"), ("在", "zài")]
    public let answer = "要"
    public var pick = "要"
    public var isCorrect: Bool { pick == answer }
}
