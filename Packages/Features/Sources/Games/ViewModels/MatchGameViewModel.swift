import Foundation
import Observation
import PresentationKit

/// Ghép bộ ba: chọn 3 thẻ cùng nghĩa (Anh – Nhật – Trung)
@MainActor @Observable
public final class MatchGameViewModel {
    public struct Tile: Identifiable, Hashable {
        public let id: Int; public let text: String; public let reading: String?; public let language: Language; public let group: String
        public init(id: Int, text: String, reading: String? = nil, language: Language, group: String) { self.id = id; self.text = text; self.reading = reading; self.language = language; self.group = group }
    }
    public private(set) var tiles: [Tile] = [
        .init(id: 0, text: "book", reading: nil, language: .english, group: "book"),
        .init(id: 1, text: "電車", reading: "でんしゃ", language: .japanese, group: "train"),
        .init(id: 2, text: "朋友", reading: nil, language: .chinese, group: "friend"),
        .init(id: 3, text: "friend", reading: nil, language: .english, group: "friend"),
        .init(id: 4, text: "本", reading: nil, language: .japanese, group: "book"),
        .init(id: 5, text: "吃", reading: nil, language: .chinese, group: "eat"),
        .init(id: 6, text: "train", reading: nil, language: .english, group: "train"),
        .init(id: 7, text: "食べる", reading: "たべる", language: .japanese, group: "eat"),
        .init(id: 8, text: "书", reading: nil, language: .chinese, group: "book"),
        .init(id: 9, text: "eat", reading: nil, language: .english, group: "eat"),
        .init(id: 10, text: "友達", reading: "ともだち", language: .japanese, group: "friend"),
        .init(id: 11, text: "火车", reading: nil, language: .chinese, group: "train"),
    ]
    public private(set) var matched: Set<String> = ["book"]
    public private(set) var selected: [Tile] = []
    public private(set) var score = 320
    public private(set) var combo = 3
    public private(set) var seconds = 42

    public func tap(_ t: Tile) {
        guard !matched.contains(t.group) else { return }
        if let i = selected.firstIndex(of: t) { selected.remove(at: i); return }
        selected.removeAll { $0.language == t.language }
        selected.append(t)
        guard selected.count == 3 else { return }
        if Set(selected.map(\.group)).count == 1 {
            matched.insert(t.group); score += 100 * combo; combo += 1
        } else { combo = 1 }
        selected = []
    }

    public func shuffle() { tiles.shuffle() }

    public func startTimer() async {
        while seconds > 0 && !Task.isCancelled {
            try? await Task.sleep(for: .seconds(1))
            seconds -= 1
        }
    }
}
