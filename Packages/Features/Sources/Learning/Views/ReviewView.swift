import SwiftUI
import PresentationKit

public struct ReviewView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: ReviewViewModel
    public init(viewModel: ReviewViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        VStack(spacing: 12) {
            TNHeader("Ôn tập · Tiếng Anh", size: 16, icon: .close, bordered: false, onBack: { router.pop() }) {
                Text("\(viewModel.index + 1) / \(viewModel.total)").font(TNFont.ui(14, .semibold)).foregroundStyle(TNColor.ink2)
            }
            HStack(spacing: 8) {
                counter("Mới", viewModel.newCount, TNColor.en); counter("Đang học", viewModel.learningCount, TNColor.warning); counter("Ôn lại", viewModel.masteredCount, TNColor.success)
            }
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 28, style: .continuous).fill(TNColor.line).padding(.horizontal, 20)
                RoundedRectangle(cornerRadius: 28, style: .continuous).fill(TNColor.track).padding(.horizontal, 10).padding(.top, 10)
                if let word = viewModel.word {
                    FlashCard(word: word) { Task { await viewModel.speakCurrent() } }
                        .padding(.top, 20)
                }
            }
            .frame(height: 460)
            Spacer(minLength: 0)
            Text("Bạn nhớ từ này đến mức nào?").font(TNFont.ui(14)).foregroundStyle(TNColor.ink2)
            HStack(spacing: 8) {
                ForEach(ReviewGrade.allCases, id: \.self) { g in
                    Button { Task { await viewModel.grade(g) } } label: {
                        VStack(spacing: 2) { Text(g.rawValue).font(TNFont.ui(15, .bold)); Text(g.intervalLabel).font(TNFont.ui(12)) }
                            .foregroundStyle(gradeStyle(g).1).frame(maxWidth: .infinity, minHeight: 64)
                            .background(gradeStyle(g).0, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .sensoryFeedback(.impact(weight: .light), trigger: viewModel.index)
        }
        .padding(.horizontal, 24).padding(.bottom, 8)
        .tnScreen()
        .task { await viewModel.load() }
    }

    private func counter(_ l: String, _ n: Int, _ c: Color) -> some View {
        HStack(spacing: 6) { Circle().fill(c).frame(width: 8, height: 8); Text(l).foregroundStyle(TNColor.ink2); Text("\(n)").bold() }
            .font(TNFont.ui(13)).frame(maxWidth: .infinity, minHeight: 36).background(TNColor.surface, in: RoundedRectangle(cornerRadius: 10))
    }
    private func gradeStyle(_ g: ReviewGrade) -> (Color, Color) {
        switch g {
        case .again: return (TNColor.jaTint, TNColor.jaInk)
        case .hard: return (TNColor.warningTint, TNColor.warningInk)
        case .good: return (TNColor.en, .white)
        case .easy: return (TNColor.successTint, TNColor.successInk)
        }
    }
}

#Preview {
    NavigationStack { ReviewView(viewModel: UseCases.preview.makeReviewViewModel()) }
        .environment(Router())
}
