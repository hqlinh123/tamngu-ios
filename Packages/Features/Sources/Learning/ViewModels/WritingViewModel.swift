import Foundation
import Observation
import CoreGraphics
import PresentationKit

/// Luyện viết Hán tự: tô theo chữ mờ, chữ lấy từ kho từ vựng (chữ đã học trước)
@MainActor @Observable
public final class WritingViewModel {
    public private(set) var characters: [HanziInfo] = []
    public private(set) var index = 0
    public private(set) var strokes: [[CGPoint]] = []
    public private(set) var current: [CGPoint] = []
    /// Hiện chữ mẫu đậm để so sánh
    public var showModel = false
    public private(set) var state: ViewState = .idle
    public var allStrokes: [[CGPoint]] { strokes + [current] }

    private let getHanzi: GetHanziUseCase
    private let speak: SpeakTextUseCase
    public init(getHanzi: GetHanziUseCase, speak: SpeakTextUseCase) { self.getHanzi = getHanzi; self.speak = speak }

    public var currentChar: HanziInfo? { characters.indices.contains(index) ? characters[index] : nil }

    public func load() async {
        state = .loading
        do {
            characters = Array(try await getHanzi.execute().prefix(20))
            state = characters.isEmpty ? .empty : .loaded
        } catch { state = .failed(ErrorMessage.from(error)) }
    }

    public func addPoint(_ point: CGPoint) { current.append(point) }
    public func endStroke() {
        guard !current.isEmpty else { return }
        strokes.append(current); current = []
    }
    public func undo() { _ = strokes.popLast() }
    public func clear() { strokes = []; current = []; showModel = false }

    public func next() { guard index + 1 < characters.count else { return }; index += 1; clear() }
    public func previous() { guard index > 0 else { return }; index -= 1; clear() }

    public func play() async {
        guard let c = currentChar else { return }
        await speak.execute(c.words.first(where: { $0.chinese == c.character })?.chinese ?? c.character, language: .chinese, rate: 0.7)
    }
}
