import SwiftUI
import PresentationKit

public struct ToneCoachView: View {
    @Environment(Router.self) private var router
    public init() {}

    public var body: some View {
        TNScroll {
            TNHeader("Thanh điệu & trọng âm", size: 19, onBack: { router.pop() })
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    (Text("买").font(TNFont.zh(24)) + Text(" mǎi · mua").font(TNFont.ui(18, .bold)))
                    Spacer(); TNTag("Tiếng Trung", tone: .zh)
                }
                PitchChart(model: [(0, 2), (0.45, 1), (0.55, 1.1), (1, 4)], user: [(0, 4.9), (0.5, 4.2), (1, 1.2)])
                    .frame(height: 124)
                    .accessibilityLabel("Đường cao độ: giọng mẫu thanh 3 xuống rồi lên, giọng bạn đi xuống như thanh 4")
                HStack(spacing: 14) { legend(TNColor.zh, "Giọng mẫu (thanh 3)"); legend(TNColor.en, "Giọng bạn") }
                TNTipCard(markdown: "Bạn đang đọc giống thanh 4 → thành **卖** mài (**bán**). Hạ giọng thật thấp rồi mới lên nhé.")
                HStack(spacing: 10) {
                    Button {} label: { TNIconLabel("Nghe mẫu", icon: .speaker) }.buttonStyle(TNPrimaryButtonStyle(background: TNColor.background, foreground: TNColor.ink, height: 46))
                    Button {} label: { TNIconLabel("Đọc lại", icon: .mic) }.buttonStyle(.tnAccent(TNColor.zh, height: 46))
                }
                .font(TNFont.ui(14, .semibold))
            }
            .tnCard()
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    (Text("Cùng là ") + Text("はし").font(TNFont.jp(15)) + Text(", khác trọng âm")).font(TNFont.ui(15, .bold))
                    Spacer(); TNTag("Tiếng Nhật", tone: .ja)
                }
                HStack(spacing: 10) { pitchCard("箸", "đôi đũa", high: [true, false]); pitchCard("橋", "cây cầu", high: [false, true]) }
            }
            .tnCard()
        }
        .tnScreen()
    }

    private func legend(_ c: Color, _ t: String) -> some View {
        HStack(spacing: 6) { Capsule().fill(c).frame(width: 16, height: 4); Text(t).font(TNFont.ui(12)).foregroundStyle(TNColor.ink2) }
    }

    private func pitchCard(_ kanji: String, _ meaning: String, high: [Bool]) -> some View {
        VStack(spacing: 4) {
            Canvas { ctx, size in
                let pts = high.enumerated().map { i, h in CGPoint(x: size.width * (i == 0 ? 0.27 : 0.73), y: h ? 18 : 50) }
                var line = Path(); line.addLines(pts)
                ctx.stroke(line, with: .color(TNColor.ja), lineWidth: 3)
                ctx.fill(Path(ellipseIn: CGRect(x: pts[0].x - 8, y: pts[0].y - 8, width: 16, height: 16)), with: .color(TNColor.ja))
                let p2 = Path(ellipseIn: CGRect(x: pts[1].x - 7, y: pts[1].y - 7, width: 14, height: 14))
                ctx.fill(p2, with: .color(.white)); ctx.stroke(p2, with: .color(TNColor.ja), lineWidth: 3)
            }
            .frame(width: 110, height: 64)
            Text("は し").font(TNFont.jp(18)); Text(kanji).font(TNFont.jp(22)); Text(meaning).font(TNFont.ui(13)).foregroundStyle(TNColor.ink2)
        }
        .frame(maxWidth: .infinity).padding(12).background(TNColor.background, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement().accessibilityLabel("\(kanji), \(meaning), \(high[0] ? "cao rồi thấp" : "thấp rồi cao")")
    }
}

#Preview {
    NavigationStack { ToneCoachView() }
        .environment(Router())
}
