import Foundation
import CoreGraphics

/// Nhận dạng chữ Hán viết tay (để tra từ). Trả về các chữ gần đúng, khả năng cao nhất trước.
public protocol HandwritingRecognitionService: Sendable {
    func recognize(strokes: [[CGPoint]], canvas: CGSize) async -> [String]
}

/// Không nhận dạng (Preview, thiết bị không hỗ trợ)
public struct NoHandwritingRecognizer: HandwritingRecognitionService {
    public init() {}
    public func recognize(strokes: [[CGPoint]], canvas: CGSize) async -> [String] { [] }
}

public struct RecognizeHandwritingUseCase: Sendable {
    public let recognizer: HandwritingRecognitionService
    public func execute(strokes: [[CGPoint]], canvas: CGSize) async -> [String] {
        guard strokes.contains(where: { $0.count > 1 }) else { return [] }
        return await recognizer.recognize(strokes: strokes, canvas: canvas)
    }
    public init(recognizer: HandwritingRecognitionService) { self.recognizer = recognizer }
}
