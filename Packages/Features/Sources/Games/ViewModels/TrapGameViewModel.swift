import Foundation
import Observation
import PresentationKit

/// Cặp bẫy Nhật – Trung: chữ giống nhau nhưng nghĩa khác
@MainActor @Observable
public final class TrapGameViewModel {
    public let options = ["Lá thư", "Giấy vệ sinh", "Găng tay"]
    public let answer = "Giấy vệ sinh"
    public var picked: String? = "Giấy vệ sinh"
    public var isCorrect: Bool { picked == answer }
}
