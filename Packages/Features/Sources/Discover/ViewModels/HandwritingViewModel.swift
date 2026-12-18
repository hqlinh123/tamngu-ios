import Foundation
import Observation
import CoreGraphics
import PresentationKit

/// Tra chữ bằng cách viết tay; nhận dạng trả về danh sách chữ gần đúng
@MainActor @Observable
public final class HandwritingViewModel {
    public let candidates = ["木", "本", "术", "未", "末"]
    public var candidate = "木"
    public private(set) var strokes: [[CGPoint]]
    public private(set) var current: [CGPoint] = []
    public var allStrokes: [[CGPoint]] { strokes + [current] }

    public init() { strokes = Self.sampleTree }

    public func addPoint(_ p: CGPoint) { current.append(p) }
    public func endStroke() { guard !current.isEmpty else { return }; strokes.append(current); current = [] }
    public func undo() { _ = strokes.popLast() }
    public func clear() { strokes = []; current = [] }

    public static let sampleTree: [[CGPoint]] = [
        [CGPoint(x: 70, y: 112), CGPoint(x: 282, y: 112)], [CGPoint(x: 176, y: 48), CGPoint(x: 176, y: 284)],
        [CGPoint(x: 170, y: 126), CGPoint(x: 130, y: 204), CGPoint(x: 66, y: 254)], [CGPoint(x: 182, y: 126), CGPoint(x: 222, y: 204), CGPoint(x: 288, y: 254)]]
}
