import SwiftUI
import PresentationKit

public struct TrapGameView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: TrapGameViewModel
    public init(viewModel: TrapGameViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScreenWithFooter(spacing: 16) {
            ExerciseProgressHeader(value: viewModel.pairs.isEmpty ? 0 : Double(min(viewModel.index, viewModel.pairs.count)) / Double(viewModel.pairs.count),
                                   label: "\(min(viewModel.index + 1, max(viewModel.pairs.count, 1)))/\(max(viewModel.pairs.count, 1))", color: TNColor.warning) { router.pop() }
            if viewModel.state == .empty {
                GameEmptyView(message: "Chưa có cặp bẫy nào được xuất bản. Đội nội dung đang bổ sung.") { router.pop() }
            } else if let p = viewModel.current {
                VStack(alignment: .leading, spacing: 12) {
                    TNTag("CẶP BẪY NHẬT – TRUNG", tone: .warning, icon: .alert)
                    Text("Chữ gần giống nhau, nghĩa khác hẳn!").font(TNFont.ui(22, .bold))
                }
                HStack(spacing: 12) {
                    trapCard("TIẾNG NHẬT", p.japanese, p.japaneseReading, p.japaneseMeaning, .ja, dashed: false)
                    trapCard("TIẾNG TRUNG", p.chinese, p.chineseReading, viewModel.picked == nil ? "= ?" : p.chineseMeaning, .zh, dashed: true)
                }
                Text("Trong tiếng Trung, \(p.chinese) nghĩa là gì?").font(TNFont.ui(15, .semibold))
                VStack(spacing: 10) {
                    ForEach(viewModel.options, id: \.self) { o in option(o) }
                }
                if viewModel.picked != nil, let tip = p.tip, !tip.isEmpty { TNTipCard(markdown: "**Mẹo nhớ:** \(tip)") }
            }
        } footer: {
            if viewModel.finished {
                Button("Xong · +\(viewModel.xp) XP") { router.pop() }.buttonStyle(.tnAccent(TNColor.success))
            } else {
                Button(viewModel.picked == nil ? "Chọn một đáp án" : "Tiếp tục") { viewModel.next() }
                    .buttonStyle(.tnAccent(viewModel.isCorrect ? TNColor.success : TNColor.warning)).disabled(viewModel.picked == nil)
            }
        }
        .overlay {
            if viewModel.finished {
                Color.black.opacity(0.25).ignoresSafeArea()
                GameResultCard(title: "Hoàn thành!", detail: "Đúng \(viewModel.correctCount)/\(viewModel.pairs.count) cặp · +\(viewModel.xp) XP",
                               onReplay: { Task { await viewModel.load() } }, onClose: { router.pop() })
            }
        }
        .tnScreen()
        .task { await viewModel.load() }
    }

    private func option(_ o: String) -> some View {
        let show = viewModel.picked != nil
        let correct = o == viewModel.answer
        let chosenWrong = show && o == viewModel.picked && !correct
        return Button { viewModel.pick(o) } label: {
            HStack(spacing: 8) {
                if show && correct { Image(.check) }
                if chosenWrong { Image(.close) }
                Text(o).font(TNFont.ui(16, show && correct ? .bold : .regular))
                Spacer()
            }
            .foregroundStyle(show && correct ? TNColor.successInk : (chosenWrong ? TNColor.jaInk : (show ? TNColor.ink3 : TNColor.ink)))
            .padding(.horizontal, 16).frame(minHeight: 54)
            .background(show && correct ? TNColor.successTint : (chosenWrong ? TNColor.jaTint : TNColor.surface), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(show && correct ? TNColor.success : TNColor.lineStrong, lineWidth: show && correct ? 2 : 1))
        }
        .buttonStyle(.plain)
        .disabled(show)
    }

    private func trapCard(_ label: String, _ w: String, _ r: String, _ m: String, _ tone: TNTone, dashed: Bool) -> some View {
        VStack(spacing: 4) {
            Text(label).font(TNFont.ui(12, .bold)).foregroundStyle(tone.ink)
            Text(w).font(tone == .ja ? TNFont.jp(40) : TNFont.zh(40))
            Text(r).font(TNFont.ui(13)).foregroundStyle(TNColor.ink3)
            Text(m).font(TNFont.ui(14, .bold)).foregroundStyle(tone.ink).padding(.horizontal, 10).padding(.vertical, 4)
                .background(tone.tint, in: RoundedRectangle(cornerRadius: 8)).padding(.top, 6)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 16)
        .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(dashed ? TNColor.zh : .clear, style: StrokeStyle(lineWidth: 2, dash: [6, 4])))
    }
}

#Preview {
    NavigationStack { TrapGameView(viewModel: UseCases.preview.makeTrapGameViewModel()) }
        .environment(Router())
}
