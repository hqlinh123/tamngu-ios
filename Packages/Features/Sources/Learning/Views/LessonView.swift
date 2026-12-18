import SwiftUI
import PresentationKit

public struct LessonView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: LessonViewModel
    public init(viewModel: LessonViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 20) {
                ExerciseProgressHeader(value: 7 / 12, label: "7/12", color: TNColor.ja) { router.pop() }
                VStack(alignment: .leading, spacing: 12) {
                    TNTag("JLPT N5 · Từ vựng", tone: .ja)
                    Text("Từ này có nghĩa là gì?").font(TNFont.ui(22, .bold))
                }
                VStack(spacing: 14) {
                    TNRubyText([.init("駅", "えき")], size: 72)
                    Button { Task { await viewModel.playWord() } } label: {
                        TNIconLabel("eki", icon: .speaker).font(TNFont.ui(14, .semibold)).foregroundStyle(TNColor.jaInk)
                            .padding(.horizontal, 16).frame(height: 44).background(TNColor.background, in: Capsule())
                    }
                    .buttonStyle(.plain).accessibilityLabel("Nghe phát âm")
                }
                .frame(maxWidth: .infinity).padding(.vertical, 28)
                .background(TNColor.surface, in: RoundedRectangle(cornerRadius: TNRadius.hero, style: .continuous))
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                    ForEach(viewModel.options, id: \.self) { o in OptionButton(title: o, state: state(for: o)) { viewModel.pick(o) } }
                }
            }
            .padding(.horizontal, 24).padding(.top, 12)
            Spacer()
            if viewModel.checked { FeedbackSheet(correct: viewModel.correct) { router.push(.writing) } }
        }
        .tnScreen()
        .animation(.snappy, value: viewModel.checked)
    }

    private func state(for o: String) -> OptionButton.State {
        guard viewModel.checked else { return .idle }
        if o == viewModel.answer { return .correct }
        return o == viewModel.picked ? .wrong : .dim
    }
}

#Preview {
    NavigationStack { LessonView(viewModel: UseCases.preview.makeLessonViewModel()) }
        .environment(Router())
}
