import Foundation
import Observation
import PresentationKit

/// Bản đồ Hán tự: một chữ Hán, cách đọc ở tiếng Nhật – Trung – Hán Việt
@MainActor @Observable
public final class HanziMapViewModel {
    public let character = "学"

    private let speakText: SpeakTextUseCase
    public init(speak: SpeakTextUseCase) { self.speakText = speak }

    public func speak(_ language: Language) async {
        await speakText.execute(language == .chinese ? character : "学ぶ", language: language, rate: 0.8)
    }
}
