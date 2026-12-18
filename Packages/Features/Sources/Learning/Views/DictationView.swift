import SwiftUI
import PresentationKit

public struct DictationView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: DictationViewModel
    public init(viewModel: DictationViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScreenWithFooter(spacing: 18) {
            ExerciseProgressHeader(value: 0.4, label: "4/10", color: TNColor.en) { router.popToRoot() }
            TNTag("NGHE & CHÉP · TIẾNG ANH", tone: .en)
            Text("Nghe và gõ lại câu bạn nghe được").font(TNFont.ui(22, .bold))
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 14) {
                    Button { Task { await viewModel.play() } } label: {
                        Image(.speaker).font(.system(size: 26, weight: .semibold)).foregroundStyle(.white)
                            .frame(width: 64, height: 64).background(TNColor.en, in: Circle())
                    }
                    .buttonStyle(.plain).accessibilityLabel("Phát câu")
                    Waveform(active: true)
                }
                HStack(spacing: 8) {
                    Button { Task { await viewModel.play(rate: 0.75) } } label: {
                        TNIconLabel("Chậm 0.75×", icon: .slow)
                    }
                    .buttonStyle(.tnSmallSoft)
                    Button("Nghe lại (\(viewModel.replays))") { Task { await viewModel.replay() } }.buttonStyle(.tnSmallSoft)
                }
            }
            .tnCard(padding: 18)
            VStack(alignment: .leading, spacing: 6) {
                Text("Câu bạn nghe được").font(TNFont.ui(14, .medium))
                TextEditor(text: $viewModel.text).font(TNFont.ui(18)).scrollContentBackground(.hidden)
                    .padding(10).frame(height: 120)
                    .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(TNColor.en, lineWidth: 2))
            }
            Text("Mẹo: không cần viết hoa hay dấu câu.").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
        } footer: {
            Button("Kiểm tra") { if viewModel.check() { router.push(.sentenceBuild) } }.buttonStyle(.tnPrimary)
        }
        .tnScreen()
    }
}

#Preview {
    NavigationStack { DictationView(viewModel: UseCases.preview.makeDictationViewModel()) }
        .environment(Router())
}
