import SwiftUI
import PresentationKit

public struct ExamPrepView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: ExamPrepViewModel
    public init(viewModel: ExamPrepViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScroll {
            TNHeader("Luyện thi", onBack: { router.pop() })
            TNSegmented(ExamPrepViewModel.Exam.allCases, selection: $viewModel.exam, height: 38) { $0.rawValue }
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Dự đoán điểm hiện tại").font(TNFont.ui(13)).foregroundStyle(TNColor.ink3)
                        (Text("5.5 ").font(TNFont.ui(44, .bold)) + Text("→ 6.5").font(TNFont.ui(18, .semibold)).foregroundStyle(TNColor.ink3))
                    }
                    Spacer()
                    Text("Còn 86 ngày").font(TNFont.ui(13, .bold)).foregroundStyle(TNColor.warningInk).padding(.horizontal, 10).padding(.vertical, 6)
                        .background(TNColor.warningTint, in: RoundedRectangle(cornerRadius: 10))
                }
                ForEach([("Listening", "6.0", 0.67), ("Reading", "5.5", 0.61), ("Writing", "5.0", 0.55), ("Speaking", "5.5", 0.61)], id: \.0) { s in
                    HStack(spacing: 10) {
                        Text(s.0).font(TNFont.ui(13)).foregroundStyle(TNColor.ink2).frame(width: 78, alignment: .leading)
                        TNProgressBar(s.2, color: TNColor.en)
                        Text(s.1).font(TNFont.ui(13, .bold)).frame(width: 28, alignment: .trailing)
                    }
                }
            }
            .tnCard()
            TNSectionTitle("Đề thi & luyện tập")
            TNGroup {
                examRow(.clock, .en, "Đề thi thử đầy đủ #3", "2 giờ 45 phút · 4 kỹ năng · AI chấm", go: true)
                examRow(.pen, .success, "Writing Task 2", "AI chấm theo 4 tiêu chí của IELTS", go: true)
                examRow(.mic, .ja, "Speaking Part 2", "Nói 2 phút với giám khảo AI", go: true)
                examRow(.target, .warning, "Luyện điểm yếu: Writing", "Kế hoạch 14 ngày tự tạo", go: false)
            }
        }
        .tnScreen()
    }

    private func examRow(_ i: TNIcon, _ t: TNTone, _ title: String, _ sub: String, go: Bool) -> some View {
        TNRow(title, subtitle: sub, leading: { TNIconBox(i, tone: t) }, trailing: {
            if go { Button("Làm") { router.push(.speaking) }.buttonStyle(.tnSmall) } else { TNChevron() }
        })
    }
}

#Preview {
    NavigationStack { ExamPrepView(viewModel: UseCases.preview.makeExamPrepViewModel()) }
        .environment(Router())
}
