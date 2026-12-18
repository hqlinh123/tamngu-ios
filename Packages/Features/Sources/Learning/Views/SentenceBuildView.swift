import SwiftUI
import PresentationKit

public struct SentenceBuildView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: SentenceBuildViewModel
    public init(viewModel: SentenceBuildViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScreenWithFooter(spacing: 18) {
            ExerciseProgressHeader(value: 0.6, label: "6/10", color: TNColor.ja) { router.popToRoot() }
            TNTag("SẮP XẾP CÂU · TIẾNG NHẬT", tone: .ja)
            Text("Dịch câu này sang tiếng Nhật").font(TNFont.ui(22, .bold))
            Text("Tôi muốn đặt phòng.").font(TNFont.ui(18, .semibold)).tnCard()
            TNFlowLayout(spacing: 8) {
                ForEach(viewModel.answer, id: \.self) { w in WordTile(text: w, used: false) { viewModel.remove(w) } }
            }
            .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading).padding(.vertical, 12)
            .overlay(alignment: .top) { Rectangle().fill(TNColor.line).frame(height: 2) }
            .overlay(alignment: .bottom) { Rectangle().fill(TNColor.line).frame(height: 2) }
            TNFlowLayout(spacing: 8, alignment: .center) {
                ForEach(viewModel.bank, id: \.self) { w in
                    WordTile(text: w, used: viewModel.answer.contains(w)) { viewModel.add(w) }
                }
            }
            .frame(maxWidth: .infinity)
        } footer: {
            Button("Kiểm tra") { router.push(.fillBlank) }.buttonStyle(.tnPrimary)
        }
        .tnScreen()
        .animation(.snappy, value: viewModel.answer)
    }
}

#Preview {
    NavigationStack { SentenceBuildView(viewModel: UseCases.preview.makeSentenceBuildViewModel()) }
        .environment(Router())
}
