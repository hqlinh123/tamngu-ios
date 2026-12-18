import SwiftUI
import PresentationKit

public struct PlacementTestView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: PlacementTestViewModel
    public init(viewModel: PlacementTestViewModel) { _viewModel = State(initialValue: viewModel) }

    private var tone: TNTone { viewModel.language.tone }

    public var body: some View {
        TNScreenWithFooter {
            TNHeader("Kiểm tra trình độ", size: 18, icon: .close, bordered: false, onBack: { router.pop() }) {
                if !viewModel.finished && viewModel.state == .loaded {
                    Text("Câu \(viewModel.answered + 1)/\(PlacementTestViewModel.questionCount)").font(TNFont.ui(14, .semibold)).foregroundStyle(TNColor.ink2)
                }
            }
            if viewModel.state == .empty {
                TNEmptyState(.alert, tone: .warning, title: "Chưa có câu hỏi", message: "Nội dung khoá học chưa sẵn sàng.") { EmptyView() }
            } else if viewModel.state == .loaded {
                ladder
                if viewModel.finished { result } else if let q = viewModel.question { questionView(q) }
            } else {
                ProgressView().frame(maxWidth: .infinity, minHeight: 200)
            }
        } footer: {
            if viewModel.finished {
                Button(viewModel.applied ? "Vào học" : "Bắt đầu từ bộ \(viewModel.recommendedUnit + 1)") {
                    Task { if !viewModel.applied { await viewModel.apply() }; router.pop() }
                }
                .buttonStyle(.tnPrimary)
            } else {
                HStack(spacing: 10) {
                    Button("Tôi không biết") { viewModel.skip() }.buttonStyle(TNOutlineButtonStyle(height: 54))
                    Button("Kiểm tra") { viewModel.check() }.buttonStyle(.tnPrimary).disabled(viewModel.choice == nil)
                }
            }
        }
        .tnScreen()
        .task { await viewModel.load() }
    }

    private var ladder: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(viewModel.finished ? "Kết quả: bộ \(viewModel.recommendedUnit + 1)" : "Đang ở mức: bộ \(viewModel.estimate + 1)").font(TNFont.ui(14, .bold))
                Spacer()
                Text(viewModel.language.vietnameseName).font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
            }
            HStack(spacing: 6) {
                ForEach(viewModel.levels.indices, id: \.self) { i in
                    let mark = viewModel.finished ? viewModel.recommendedUnit : viewModel.estimate
                    VStack(spacing: 6) {
                        Capsule().fill(i <= mark ? tone.ink : TNColor.track).frame(height: 8)
                        Text("\(i + 1)").font(TNFont.ui(12, i == mark ? .bold : .regular)).foregroundStyle(i == mark ? tone.ink : TNColor.ink3)
                    }
                }
            }
            Text("Độ khó tự điều chỉnh theo câu trả lời").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
        }
        .tnCard()
    }

    @ViewBuilder private func questionView(_ q: Exercise) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            TNTag(viewModel.levels[viewModel.estimate].title.uppercased(), tone: tone)
            Text(q.kind == .chooseMeaning ? "Từ này nghĩa là gì?" : q.kind == .chooseWord ? "Chọn từ đúng nghĩa" : "Chọn từ điền vào chỗ trống").font(TNFont.ui(21, .bold))
        }
        VStack(alignment: .leading, spacing: 6) {
            Text(q.prompt).font(q.kind == .chooseWord ? TNFont.ui(22, .semibold) : TNFont.script(q.language.script, q.kind == .fillBlank ? 22 : 34))
            if let r = q.promptReading, q.kind == .chooseMeaning { Text(r).font(TNFont.ui(14)).foregroundStyle(TNColor.ink3) }
            if let h = q.hint, q.kind == .fillBlank { Text(h).font(TNFont.ui(13)).foregroundStyle(TNColor.ink3) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .tnCard(padding: 18)
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
            ForEach(q.options, id: \.self) { o in
                Button { viewModel.choice = o } label: {
                    Text(o).font(q.kind == .chooseMeaning ? TNFont.ui(17, .semibold) : TNFont.script(q.language.script, 20))
                        .multilineTextAlignment(.center).padding(6)
                        .frame(maxWidth: .infinity, minHeight: 60)
                        .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(viewModel.choice == o ? TNColor.en : TNColor.lineStrong, lineWidth: viewModel.choice == o ? 3 : 1))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var result: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Bạn nên bắt đầu từ bộ “\(viewModel.levels[viewModel.recommendedUnit].title)”").font(TNFont.ui(20, .bold))
            Text(viewModel.recommendedUnit == 0
                 ? "Mình sẽ học từ đầu cho chắc nhé."
                 : "Các bộ trước đó được đánh dấu đã học. Bạn vẫn có thể quay lại ôn bất cứ lúc nào.")
                .font(TNFont.ui(15)).foregroundStyle(TNColor.ink2)
        }
        .tnCard()
    }
}

#Preview {
    NavigationStack { PlacementTestView(viewModel: UseCases.preview.makePlacementTestViewModel()) }
        .environment(Router())
}
