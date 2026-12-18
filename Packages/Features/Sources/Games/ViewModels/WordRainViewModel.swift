import Foundation
import Observation
import CoreGraphics
import PresentationKit

/// Mưa chữ: gõ nghĩa tiếng Việt để bắn rơi từ
@MainActor @Observable
public final class WordRainViewModel {
    public struct Drop: Identifiable { public let id = UUID(); public var text: String; public var language: Language; public var x: CGFloat; public var y: CGFloat; public var meaning: String
        public init(text: String, language: Language, x: CGFloat, y: CGFloat, meaning: String) { self.text = text; self.language = language; self.x = x; self.y = y; self.meaning = meaning }
    }
    public var drops: [Drop] = [
        .init(text: "apple", language: .english, x: 24, y: 30, meaning: "quả táo"),
        .init(text: "猫", language: .japanese, x: 200, y: 70, meaning: "con mèo"),
        .init(text: "苹果", language: .chinese, x: 110, y: 160, meaning: "quả táo"),
        .init(text: "rain", language: .english, x: 240, y: 230, meaning: "mưa"),
        .init(text: "りんご", language: .japanese, x: 30, y: 300, meaning: "quả táo"),
        .init(text: "猫咪", language: .chinese, x: 170, y: 372, meaning: "con mèo"),
    ]
    public var input = "con mè"
    public var score = 1240
    public var lives = 2
    public func fire() {
        let hit = drops.filter { $0.meaning == input.lowercased() }
        guard !hit.isEmpty else { return }
        score += hit.count * 50 * (hit.count > 1 ? 2 : 1)
        drops.removeAll { $0.meaning == input.lowercased() }
        input = ""
    }
    public func tick() {
        for i in drops.indices { drops[i].y += 2 }
        if drops.contains(where: { $0.y > 420 }) { lives = max(0, lives - 1); drops.removeAll { $0.y > 420 } }
    }
}
