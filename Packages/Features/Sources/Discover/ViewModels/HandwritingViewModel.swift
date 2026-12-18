import Foundation
import Observation
import CoreGraphics
import PresentationKit

/// Tra chữ bằng cách viết tay: nhận dạng nét vẽ thành chữ (Vision, trên máy) rồi tra trong từ điển của app
@MainActor @Observable
public final class HandwritingViewModel {
    public private(set) var candidates: [String] = []
    public private(set) var candidate: String?
    public private(set) var results: [Word] = []
    public private(set) var strokes: [[CGPoint]] = []
    public private(set) var current: [CGPoint] = []
    public private(set) var recognizing = false
    public private(set) var savedIDs: Set<String> = []
    public var canvas: CGSize = CGSize(width: 340, height: 300)
    public var allStrokes: [[CGPoint]] { strokes + [current] }

    private let recognize: RecognizeHandwritingUseCase
    private let search: SearchWordsUseCase
    private let save: SaveWordUseCase
    private var pending: Task<Void, Never>?

    public init(recognize: RecognizeHandwritingUseCase, search: SearchWordsUseCase, save: SaveWordUseCase) {
        self.recognize = recognize; self.search = search; self.save = save
    }

    public func addPoint(_ p: CGPoint) { current.append(p) }
    public func endStroke() {
        guard !current.isEmpty else { return }
        strokes.append(current); current = []
        scheduleRecognition()
    }
    public func undo() { _ = strokes.popLast(); scheduleRecognition() }
    public func clear() { strokes = []; current = []; candidates = []; candidate = nil; results = [] }

    private func scheduleRecognition() {
        pending?.cancel()
        pending = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(350))
            guard let self, !Task.isCancelled else { return }
            self.recognizing = true
            let found = await self.recognize.execute(strokes: self.strokes, canvas: self.canvas)
            guard !Task.isCancelled else { return }
            self.recognizing = false
            self.candidates = found
            if let first = found.first { await self.choose(first) } else { self.candidate = nil; self.results = [] }
        }
    }

    public func choose(_ c: String) async {
        candidate = c
        results = Array(((try? await search.execute(c)) ?? []).prefix(5))
    }

    public func saveWord(_ w: Word) async {
        do { try await save.execute(w); savedIDs.insert(w.id) } catch {}
    }
}
