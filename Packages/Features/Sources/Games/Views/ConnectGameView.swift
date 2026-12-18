import SwiftUI
import PresentationKit

public struct ConnectGameView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: ConnectGameViewModel
    public init(viewModel: ConnectGameViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScreenWithFooter(spacing: 16) {
            GameHeader(title: "Nối dây tam ngữ", time: "0:51") { router.pop() }
            Text("Kéo dây nối một từ Anh → Nhật → Trung cùng nghĩa.").font(TNFont.ui(14)).foregroundStyle(TNColor.ink2)
            GeometryReader { geo in
                let colW = (geo.size.width - 86) / 3, rowH: CGFloat = 56, gap: CGFloat = 14
                ZStack(alignment: .topLeading) {
                    Path { p in
                        for l in viewModel.links {
                            let x1 = CGFloat(l.col) * (colW + 43) + colW, x2 = x1 + 43
                            let y1 = CGFloat(l.from) * (rowH + gap) + rowH / 2, y2 = CGFloat(l.to) * (rowH + gap) + rowH / 2
                            p.move(to: CGPoint(x: x1, y: y1)); p.addCurve(to: CGPoint(x: x2, y: y2), control1: CGPoint(x: x1 + 22, y: y1), control2: CGPoint(x: x2 - 22, y: y2))
                        }
                    }
                    .stroke(TNColor.success, lineWidth: 3)
                    HStack(alignment: .top, spacing: 43) {
                        column(viewModel.en, .english, done: viewModel.doneEN, active: 3)
                        column(viewModel.jp, .japanese, done: viewModel.doneJP, active: 4)
                        column(viewModel.zh, .chinese, done: viewModel.doneZH, active: nil)
                    }
                }
            }
            .frame(height: 336)
            .padding(.top, 20)
            .overlay(alignment: .top) {
                HStack {
                    ForEach([("ANH", TNColor.enInk), ("NHẬT", TNColor.jaInk), ("TRUNG", TNColor.zhInk)], id: \.0) { t in
                        Text(t.0).font(TNFont.ui(12, .bold)).foregroundStyle(t.1).frame(maxWidth: .infinity)
                    }
                }
            }
            HStack(spacing: 10) {
                GameStat(label: "Đã nối", value: "2 / 5"); GameStat(label: "Điểm", value: "180"); GameStat(label: "Combo", value: "×2", tone: .warning)
            }
        } footer: {
            Button {} label: { TNIconLabel("Nghe cả 3 cách đọc", icon: .speaker) }.buttonStyle(.tnOutline)
        }
        .tnScreen()
    }

    private func column(_ words: [String], _ lang: Language, done: Set<Int>, active: Int?) -> some View {
        VStack(spacing: 14) {
            ForEach(words.indices, id: \.self) { i in
                Text(words[i]).font(TNFont.script(lang.script, lang == .english ? 16 : 19))
                    .foregroundStyle(done.contains(i) ? TNColor.successInk : TNColor.ink)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(done.contains(i) ? TNColor.successTint : TNColor.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(active == i ? TNColor.en : (done.contains(i) ? .clear : TNColor.lineStrong), lineWidth: active == i ? 3 : 1))
            }
        }
    }
}

#Preview {
    NavigationStack { ConnectGameView(viewModel: UseCases.preview.makeConnectGameViewModel()) }
        .environment(Router())
}
