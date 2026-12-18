import SwiftUI
import PresentationKit

public struct MatchGameView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: MatchGameViewModel
    public init(viewModel: MatchGameViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScreenWithFooter(spacing: 16) {
            GameHeader(title: "Ghép bộ ba · Đồ vật", time: "0:\(String(format: "%02d", viewModel.seconds))") { router.pop() }
            HStack(spacing: 10) {
                GameStat(label: "Điểm", value: "\(viewModel.score)")
                GameStat(label: "Đã ghép", value: "\(viewModel.matched.count) / 4")
                GameStat(label: "Combo", value: "×\(viewModel.combo)", tone: .warning)
            }
            Text("Chọn 3 thẻ cùng nghĩa: một Anh, một Nhật, một Trung.").font(TNFont.ui(14)).foregroundStyle(TNColor.ink2)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(viewModel.tiles) { t in
                    let done = viewModel.matched.contains(t.group)
                    let sel = viewModel.selected.contains(t)
                    Button { viewModel.tap(t) } label: {
                        VStack(spacing: 2) {
                            Text(t.text).font(TNFont.script(t.language.script, t.language == .english ? 18 : 26))
                            if done { Text("✓ đã ghép").font(TNFont.ui(11)) }
                            else if let r = t.reading { Text(r).font(TNFont.ui(11)).foregroundStyle(TNColor.ink3) }
                        }
                        .foregroundStyle(done ? TNColor.successInk : TNColor.ink)
                        .frame(maxWidth: .infinity, minHeight: 92)
                        .background(done ? TNColor.successTint : TNColor.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(sel ? TNColor.en : (done ? .clear : TNColor.lineStrong), lineWidth: sel ? 3 : 1))
                    }
                    .buttonStyle(.plain)
                    .sensoryFeedback(.selection, trigger: sel)
                }
            }
        } footer: {
            HStack(spacing: 10) {
                Button {} label: { TNIconLabel("Gợi ý (2)", icon: .bulb) }.buttonStyle(.tnOutline)
                Button { viewModel.shuffle() } label: { TNIconLabel("Xáo thẻ", icon: .shuffle) }.buttonStyle(.tnOutline)
            }
        }
        .tnScreen()
        .task { await viewModel.startTimer() }
        .animation(.snappy, value: viewModel.tiles)
    }
}

#Preview {
    NavigationStack { MatchGameView(viewModel: UseCases.preview.makeMatchGameViewModel()) }
        .environment(Router())
}
