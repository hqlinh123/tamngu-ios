import Foundation
import Observation
import PresentationKit

/// Cặp bẫy Nhật – Trung: chữ giống nhau nhưng nghĩa khác. Cặp bẫy do trang quản trị biên soạn.
@MainActor @Observable
public final class TrapGameViewModel {
    public private(set) var pairs: [TrapPair] = []
    public private(set) var index = 0
    public private(set) var options: [String] = []
    public private(set) var picked: String?
    public private(set) var correctCount = 0
    public private(set) var state: ViewState = .idle

    private let words: GetGameWordsUseCase
    public init(words: GetGameWordsUseCase) { self.words = words }

    public var current: TrapPair? { pairs.indices.contains(index) ? pairs[index] : nil }
    public var answer: String { current?.chineseMeaning ?? "" }
    public var isCorrect: Bool { picked == answer }
    public var finished: Bool { state == .loaded && index >= pairs.count }
    public var xp: Int { correctCount * 15 }

    public func load() async {
        state = .loading
        do {
            pairs = Array(try await words.traps().shuffled().prefix(8))
            guard !pairs.isEmpty else { state = .empty; return }
            index = 0; correctCount = 0
            makeOptions()
            state = .loaded
        } catch { state = .failed(ErrorMessage.from(error)) }
    }

    /// Phương án: nghĩa tiếng Trung (đúng), nghĩa tiếng Nhật (cái bẫy) và một nghĩa của cặp khác
    private func makeOptions() {
        guard let p = current else { options = []; return }
        var list = [p.chineseMeaning]
        if p.japaneseMeaning != p.chineseMeaning { list.append(p.japaneseMeaning) }
        let others = pairs.filter { $0.id != p.id }.flatMap { [$0.chineseMeaning, $0.japaneseMeaning] }.filter { !list.contains($0) }
        if let extra = others.randomElement() { list.append(extra) }
        options = list.shuffled()
        picked = nil
    }

    public func pick(_ option: String) {
        guard picked == nil else { return }
        picked = option
        if option == answer { correctCount += 1 }
        if let id = current?.id { let ok = option == answer; Task { await words.record(trap: id, correct: ok) } }
    }

    public func next() {
        index += 1
        makeOptions()
    }
}
