import SwiftUI
import PresentationKit

public struct ConnectGameView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: ConnectGameViewModel
    public init(viewModel: ConnectGameViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScreenWithFooter(spacing: 16) {
            GameHeader(title: "Nối dây tam ngữ", time: "\(viewModel.seconds / 60):\(String(format: "%02d", viewModel.seconds % 60))") { router.pop() }
            Text("Chạm một từ Anh → từ Nhật cùng nghĩa → từ Trung cùng nghĩa.").font(TNFont.ui(14)).foregroundStyle(TNColor.ink2)
            if viewModel.state == .empty {
                GameEmptyView(message: "Kho từ chưa đủ 5 từ có cả 3 ngôn ngữ.") { router.pop() }
            } else {
                board
            }
            HStack(spacing: 10) {
                GameStat(label: "Đã nối", value: "\(viewModel.completed) / \(ConnectGameViewModel.rows)")
                GameStat(label: "Điểm", value: "\(viewModel.score)")
                GameStat(label: "Combo", value: "×\(viewModel.combo)", tone: .warning)
            }
        } footer: {
            Button { Task { await viewModel.speakSelected() } } label: { TNIconLabel("Nghe cả 3 cách đọc", icon: .speaker) }
                .buttonStyle(.tnOutline).disabled(viewModel.selected == nil)
        }
        .overlay {
            if viewModel.finished {
                Color.black.opacity(0.25).ignoresSafeArea()
                GameResultCard(title: viewModel.completed == ConnectGameViewModel.rows ? "Nối xong cả 5 dây!" : "Hết giờ",
                               detail: "\(viewModel.score) điểm · \(viewModel.completed)/\(ConnectGameViewModel.rows) dây hoàn chỉnh",
                               onReplay: { Task { await viewModel.load() } }, onClose: { router.pop() })
            }
        }
        .tnScreen()
        .task { await viewModel.load() }
        .task { await viewModel.runTimer() }
    }

    private var board: some View {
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
                    ForEach(0..<3, id: \.self) { col in column(col) }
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
        .animation(.snappy, value: viewModel.links)
    }

    private func column(_ col: Int) -> some View {
        let lang = Language.allCases[col]
        return VStack(spacing: 14) {
            ForEach(Array(viewModel.columns[col].enumerated()), id: \.offset) { row, cell in
                let linked = viewModel.isLinked(col: col, row: row)
                let sel = viewModel.isSelected(col: col, row: row)
                let wrong = viewModel.isWrong(col: col, row: row)
                Button { viewModel.tap(col: col, row: row) } label: {
                    VStack(spacing: 0) {
                        Text(cell.text).font(TNFont.script(lang.script, lang == .english ? 15 : 19)).lineLimit(1).minimumScaleFactor(0.6)
                        if let r = cell.reading { Text(r).font(TNFont.ui(10)).foregroundStyle(TNColor.ink3).lineLimit(1) }
                    }
                    .padding(.horizontal, 4)
                    .foregroundStyle(linked ? TNColor.successInk : TNColor.ink)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .background(linked ? TNColor.successTint : (wrong ? TNColor.jaTint : TNColor.surface), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(sel ? TNColor.en : (linked ? .clear : TNColor.lineStrong), lineWidth: sel ? 3 : 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(cell.text), \(lang.vietnameseName)\(linked ? ", đã nối" : "")")
                .sensoryFeedback(.error, trigger: wrong)
            }
        }
    }
}

#Preview {
    NavigationStack { ConnectGameView(viewModel: UseCases.preview.makeConnectGameViewModel()) }
        .environment(Router())
}
