import SwiftUI
import PresentationKit

/// Linh vật "Ngữ": thân xanh, 3 chấm màu ba ngôn ngữ trên đầu
public struct Mascot: View {
    public init() {}
    public var body: some View {
        Canvas { ctx, s in
            let w = s.width / 96
            ctx.fill(Path(ellipseIn: CGRect(x: 10 * w, y: 22 * w, width: 76 * w, height: 68 * w)), with: .color(TNColor.en))
            for (x, y, c) in [(26.0, 20.0, TNColor.ja), (48.0, 14.0, TNColor.zh), (70.0, 20.0, TNColor.warning)] {
                ctx.fill(Path(ellipseIn: CGRect(x: (x - 9) * w, y: (y - 9) * w, width: 18 * w, height: 18 * w)), with: .color(c))
            }
            for x in [34.0, 62.0] {
                ctx.fill(Path(ellipseIn: CGRect(x: (x - 9) * w, y: 41 * w, width: 18 * w, height: 18 * w)), with: .color(.white))
                ctx.fill(Path(ellipseIn: CGRect(x: (x - 2) * w, y: 47 * w, width: 8 * w, height: 8 * w)), with: .color(Color(hex: 0x101626)))
            }
            var smile = Path(); smile.move(to: CGPoint(x: 38 * w, y: 70 * w)); smile.addQuadCurve(to: CGPoint(x: 58 * w, y: 70 * w), control: CGPoint(x: 48 * w, y: 78 * w))
            ctx.stroke(smile, with: .color(.white), style: StrokeStyle(lineWidth: 3 * w, lineCap: .round))
        }
        .accessibilityLabel("Linh vật Ngữ")
    }
}
