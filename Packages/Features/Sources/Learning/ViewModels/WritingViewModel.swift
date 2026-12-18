import Foundation
import Observation
import CoreGraphics
import PresentationKit

/// Luyện viết Hán tự: giữ các nét người học vẽ trên khung
@MainActor @Observable
public final class WritingViewModel {
    public let doneStrokes = 3
    public let totalStrokes = 8
    public private(set) var strokes: [[CGPoint]] = []
    public private(set) var current: [CGPoint] = []
    public var allStrokes: [[CGPoint]] { strokes + [current] }

    public func addPoint(_ point: CGPoint) { current.append(point) }

    public func endStroke() {
        guard !current.isEmpty else { return }
        strokes.append(current)
        current = []
    }

    public func clear() { strokes = []; current = [] }
}
