import Foundation
import Observation
import PresentationKit

/// Ghép bộ ba: chọn 3 thẻ cùng nghĩa (Anh – Nhật – Trung). Mỗi ván lấy 4 từ từ kho từ vựng.
@MainActor @Observable
public final class MatchGameViewModel {
    public struct Tile: Identifiable, Hashable {
        public let id: Int; public let text: String; public let reading: String?; public let language: Language; public let group: String
    }
    public static let groupCount = 4, roundSeconds = 60

    public private(set) var tiles: [Tile] = []
    public private(set) var matched: Set<String> = []
    public private(set) var selected: [Tile] = []
    public private(set) var hinted: Set<Int> = []
    public private(set) var hintsLeft = 2
    public private(set) var score = 0
    public private(set) var combo = 1
    public private(set) var seconds = roundSeconds
    public private(set) var mistakes = 0
    public private(set) var state: ViewState = .idle

    private let words: GetGameWordsUseCase
    public init(words: GetGameWordsUseCase) { self.words = words }

    public var finished: Bool { state == .loaded && (matched.count == Self.groupCount || seconds == 0) }
    public var won: Bool { matched.count == Self.groupCount }

    public func load() async {
        state = .loading
        do {
            let list = try await words.execute(count: Self.groupCount)
            guard list.count == Self.groupCount else { state = .empty; return }
            var id = 0
            tiles = list.flatMap { w in Language.allCases.map { lang in
                defer { id += 1 }
                let t = w.gameText(lang)
                return Tile(id: id, text: t.text, reading: t.reading, language: lang, group: w.id)
            } }.shuffled()
            matched = []; selected = []; hinted = []; hintsLeft = 2; score = 0; combo = 1; mistakes = 0; seconds = Self.roundSeconds
            state = .loaded
        } catch { state = .failed(ErrorMessage.from(error)) }
    }

    public func tap(_ t: Tile) {
        guard !finished, !matched.contains(t.group) else { return }
        if let i = selected.firstIndex(of: t) { selected.remove(at: i); return }
        selected.removeAll { $0.language == t.language }
        selected.append(t)
        guard selected.count == 3 else { return }
        if Set(selected.map(\.group)).count == 1 {
            matched.insert(t.group); score += 100 * combo; combo += 1
            hinted.subtract(selected.map(\.id))
        } else { combo = 1; mistakes += 1 }
        selected = []
    }

    /// Làm sáng 3 thẻ của một nhóm chưa ghép
    public func hint() {
        guard hintsLeft > 0, let group = tiles.first(where: { !matched.contains($0.group) })?.group else { return }
        hinted = Set(tiles.filter { $0.group == group }.map(\.id)); hintsLeft -= 1; combo = 1
    }

    public func shuffle() { tiles.shuffle() }

    public func runTimer() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(1))
            if state == .loaded, !finished, seconds > 0 { seconds -= 1 }
        }
    }
}
