#if canImport(Vision)
import Foundation
import CoreGraphics
import Vision
import Domain

/// Nhận dạng chữ viết tay bằng Vision (chạy trên máy, không gửi dữ liệu đi đâu):
/// vẽ các nét thành ảnh đen trên nền trắng rồi đọc chữ Trung/Nhật.
public struct VisionHandwritingRecognizer: HandwritingRecognitionService {
    public init() {}

    public func recognize(strokes: [[CGPoint]], canvas: CGSize) async -> [String] {
        guard let image = Self.render(strokes: strokes, canvas: canvas) else { return [] }
        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { req, _ in
                let candidates = (req.results as? [VNRecognizedTextObservation] ?? [])
                    .flatMap { $0.topCandidates(5).map(\.string) }
                continuation.resume(returning: Self.characters(from: candidates))
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = false
            request.recognitionLanguages = ["zh-Hans", "ja-JP", "zh-Hant"]
            do { try VNImageRequestHandler(cgImage: image).perform([request]) }
            catch { continuation.resume(returning: []) }
        }
    }

    /// Tách các chữ Hán/kana, bỏ trùng, giữ thứ tự khả năng
    static func characters(from candidates: [String]) -> [String] {
        var seen: [String] = []
        for s in candidates {
            let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.count > 1, !seen.contains(trimmed), trimmed.count <= 4 { seen.append(trimmed) }
            for ch in trimmed where ch.unicodeScalars.allSatisfy({ (0x3040...0x30FF).contains($0.value) || (0x4E00...0x9FFF).contains($0.value) }) {
                let c = String(ch)
                if !seen.contains(c) { seen.append(c) }
            }
        }
        return Array(seen.prefix(6))
    }

    static func render(strokes: [[CGPoint]], canvas: CGSize) -> CGImage? {
        let scale: CGFloat = 2, w = Int(canvas.width * scale), h = Int(canvas.height * scale)
        guard w > 0, h > 0, let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                                 space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return nil }
        ctx.setFillColor(gray: 1, alpha: 1); ctx.fill(CGRect(x: 0, y: 0, width: w, height: h))
        // Gốc toạ độ CGContext ở dưới trái, nét vẽ SwiftUI ở trên trái
        ctx.translateBy(x: 0, y: CGFloat(h)); ctx.scaleBy(x: scale, y: -scale)
        ctx.setStrokeColor(gray: 0, alpha: 1); ctx.setLineWidth(11); ctx.setLineCap(.round); ctx.setLineJoin(.round)
        for s in strokes where s.count > 1 { ctx.addLines(between: s); ctx.strokePath() }
        return ctx.makeImage()
    }
}
#endif
