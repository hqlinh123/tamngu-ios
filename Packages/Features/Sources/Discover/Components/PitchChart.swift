import SwiftUI
import PresentationKit

/// Biểu đồ cao độ 5 mức (thang thanh điệu tiếng Trung)
public struct PitchChart: View {
    public let model: [(Double, Double)]   // (vị trí 0…1, cao độ 1…5)
    public let user: [(Double, Double)]
    public var body: some View {
        Canvas { ctx, size in
            let left: CGFloat = 24
            func pt(_ p: (Double, Double)) -> CGPoint {
                CGPoint(x: left + 10 + (size.width - left - 16) * p.0, y: 10 + (size.height - 20) * (5 - p.1) / 4)
            }
            for level in 1...5 {
                let y = 10 + (size.height - 20) * CGFloat(5 - level) / 4
                var g = Path(); g.move(to: CGPoint(x: left, y: y)); g.addLine(to: CGPoint(x: size.width, y: y))
                ctx.stroke(g, with: .color(TNColor.track), lineWidth: 1)
                ctx.draw(Text("\(level)").font(.system(size: 10)).foregroundStyle(TNColor.ink3), at: CGPoint(x: 8, y: y))
            }
            ctx.stroke(curve(model.map(pt)), with: .color(TNColor.zh), style: StrokeStyle(lineWidth: 5, lineCap: .round))
            ctx.stroke(curve(user.map(pt)), with: .color(TNColor.en), style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: [8, 6]))
        }
    }
    private func curve(_ pts: [CGPoint]) -> Path {
        var p = Path(); guard let f = pts.first else { return p }
        p.move(to: f)
        for i in 1..<pts.count {
            let a = pts[i - 1], b = pts[i]
            p.addQuadCurve(to: CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2), control: a)
            if i == pts.count - 1 { p.addQuadCurve(to: b, control: CGPoint(x: (a.x + b.x) / 2 + (b.x - a.x) / 4, y: b.y)) }
        }
        return p
    }
}
