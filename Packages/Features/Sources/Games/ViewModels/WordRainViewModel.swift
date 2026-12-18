import Foundation
import Observation
import PresentationKit

/// Mưa chữ: gõ nghĩa tiếng Việt để bắn rơi từ. Từ lấy từ kho từ vựng; chữ rơi nhanh dần theo cấp.
@MainActor @Observable
public final class WordRainViewModel {
    public struct Drop: Identifiable {
        public let id = UUID(); public var text: String; public var language: Language
        /// Vị trí ngang 0…1 (View nhân với bề rộng), dọc tính bằng điểm
        public var x: Double; public var y: Double; public var meaning: String
    }
    public static let fieldHeight = 470.0, groundHeight = 30.0

    public private(set) var drops: [Drop] = []
    public var input = ""
    public private(set) var score = 0
    public private(set) var lives = 3
    public private(set) var combo = 0
    public private(set) var hits = 0
    public private(set) var state: ViewState = .idle
    private var pool: [Word] = []
    private var sinceSpawn = 0.0

    private let words: GetGameWordsUseCase
    public init(words: GetGameWordsUseCase) { self.words = words }

    public var level: Int { score / 500 + 1 }
    public var finished: Bool { state == .loaded && lives == 0 }

    public func load() async {
        state = .loading
        do {
            pool = try await words.execute(count: 24)
            guard pool.count >= 4 else { state = .empty; return }
            drops = []; input = ""; score = 0; lives = 3; combo = 0; hits = 0; sinceSpawn = 99
            state = .loaded
        } catch { state = .failed(ErrorMessage.from(error)) }
    }

    static func normalize(_ s: String) -> String {
        s.lowercased().trimmingCharacters(in: .whitespacesAndNewlines).split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    public func fire() {
        let typed = Self.normalize(input)
        guard !typed.isEmpty, !finished else { return }
        let hit = drops.filter { Self.normalize($0.meaning) == typed }
        guard !hit.isEmpty else { combo = 0; return }
        combo += 1; hits += hit.count
        score += hit.count * 50 * (hit.count > 1 ? 2 : 1) * min(combo, 5)
        drops.removeAll { Self.normalize($0.meaning) == typed }
        input = ""
    }

    /// Gọi đều đặn từ View (dt giây)
    public func tick(_ dt: Double) {
        guard state == .loaded, !finished else { return }
        let speed = 22 + Double(level - 1) * 8 // điểm/giây
        for i in drops.indices { drops[i].y += speed * dt }
        let floor = Self.fieldHeight - Self.groundHeight - 36
        let landed = drops.filter { $0.y > floor }.count
        if landed > 0 { lives = max(0, lives - landed); combo = 0; drops.removeAll { $0.y > floor } }
        sinceSpawn += dt
        let interval = max(0.9, 2.2 - Double(level) * 0.15)
        if sinceSpawn >= interval, drops.count < 7, let w = pool.randomElement() {
            sinceSpawn = 0
            let lang = Language.allCases.randomElement()!
            drops.append(Drop(text: w.surface(in: lang), language: lang, x: .random(in: 0...1), y: 0, meaning: w.vietnamese))
        }
    }
}
