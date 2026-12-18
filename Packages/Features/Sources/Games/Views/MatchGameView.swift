import SwiftUI
import PresentationKit

public struct MatchGameView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: MatchGameViewModel
    public init(viewModel: MatchGameViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScreenWithFooter(spacing: 16) {
            GameHeader(title: "Ghép bộ ba", time: "\(viewModel.seconds / 60):\(String(format: "%02d", viewModel.seconds % 60))") { router.pop() }
            HStack(spacing: 10) {
                GameStat(label: "Điểm", value: "\(viewModel.score)")
                GameStat(label: "Đã ghép", value: "\(viewModel.matched.count) / \(MatchGameViewModel.groupCount)")
                GameStat(label: "Combo", value: "×\(viewModel.combo)", tone: .warning)
            }
            Text("Chọn 3 thẻ cùng nghĩa: một Anh, một Nhật, một Trung.").font(TNFont.ui(14)).foregroundStyle(TNColor.ink2)
            if viewModel.state == .empty {
                GameEmptyView(message: "Kho từ chưa đủ 4 từ có cả 3 ngôn ngữ.") { router.pop() }
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                    ForEach(viewModel.tiles) { t in tile(t) }
                }
            }
        } footer: {
            HStack(spacing: 10) {
                Button { viewModel.hint() } label: { TNIconLabel("Gợi ý (\(viewModel.hintsLeft))", icon: .bulb) }
                    .buttonStyle(.tnOutline).disabled(viewModel.hintsLeft == 0 || viewModel.finished)
                Button { viewModel.shuffle() } label: { TNIconLabel("Xáo thẻ", icon: .shuffle) }.buttonStyle(.tnOutline)
            }
        }
        .overlay {
            if viewModel.finished {
                Color.black.opacity(0.25).ignoresSafeArea()
                GameResultCard(title: viewModel.won ? "Xuất sắc!" : "Hết giờ",
                               detail: "\(viewModel.score) điểm · ghép \(viewModel.matched.count)/\(MatchGameViewModel.groupCount) bộ · \(viewModel.mistakes) lần chọn nhầm",
                               onReplay: { Task { await viewModel.load() } }, onClose: { router.pop() })
            }
        }
        .tnScreen()
        .task { await viewModel.load() }
        .task { await viewModel.runTimer() }
        .animation(.snappy, value: viewModel.tiles)
    }

    private func tile(_ t: MatchGameViewModel.Tile) -> some View {
        let done = viewModel.matched.contains(t.group)
        let sel = viewModel.selected.contains(t)
        let hint = viewModel.hinted.contains(t.id)
        return Button { viewModel.tap(t) } label: {
            VStack(spacing: 2) {
                Text(t.text).font(TNFont.script(t.language.script, t.language == .english ? 18 : 26)).minimumScaleFactor(0.6).lineLimit(1)
                if done { Text("✓ đã ghép").font(TNFont.ui(11)) }
                else if let r = t.reading { Text(r).font(TNFont.ui(11)).foregroundStyle(TNColor.ink3).lineLimit(1) }
            }
            .padding(.horizontal, 6)
            .foregroundStyle(done ? TNColor.successInk : TNColor.ink)
            .frame(maxWidth: .infinity, minHeight: 92)
            .background(done ? TNColor.successTint : (hint ? TNColor.warningTint : TNColor.surface), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(sel ? TNColor.en : (done ? .clear : TNColor.lineStrong), lineWidth: sel ? 3 : 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(t.text), \(t.language.vietnameseName)\(done ? ", đã ghép" : "")")
        .sensoryFeedback(.selection, trigger: sel)
    }
}

#Preview {
    NavigationStack { MatchGameView(viewModel: UseCases.preview.makeMatchGameViewModel()) }
        .environment(Router())
}
