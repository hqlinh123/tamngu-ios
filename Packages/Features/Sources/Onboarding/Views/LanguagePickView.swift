import SwiftUI
import PresentationKit

public struct LanguagePickView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: LanguagePickViewModel
    public init(viewModel: LanguagePickViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScreenWithFooter {
            HStack {
                TNCircleButton(.back, label: "Quay lại") { router.pop() }
                Spacer()
                StepDots(total: 3, current: 2)
                Spacer()
                Color.clear.frame(width: 44, height: 44)
            }
            VStack(alignment: .leading, spacing: 10) {
                Text("Bạn muốn học ngôn ngữ nào?").font(TNFont.ui(30, .bold))
                Text("Chọn một hoặc nhiều — đổi lúc nào cũng được.").font(TNFont.ui(15)).foregroundStyle(TNColor.ink3)
            }
            .padding(.top, 10)
            VStack(spacing: 12) {
                ForEach(Language.allCases) { lang in
                    LanguageCard(language: lang, selected: viewModel.selected.contains(lang)) { viewModel.toggle(lang) }
                }
            }
            Text("Trình độ hiện tại").font(TNFont.ui(15, .semibold)).padding(.top, 10)
            TNFlowLayout(spacing: 8) {
                ForEach(Proficiency.allCases, id: \.self) { p in
                    TNChip(p.rawValue, selected: viewModel.level == p, height: 44) { viewModel.level = p }
                }
                TNChip("Làm bài kiểm tra", dashed: true, height: 44) { router.push(.placementTest) }
            }
        } footer: {
            Button("Tiếp tục") { viewModel.savePreferences(); router.push(.signup) }
                .buttonStyle(.tnPrimary)
                .disabled(viewModel.selected.isEmpty)
        }
        .tnScreen()
    }
}

#Preview {
    NavigationStack { LanguagePickView(viewModel: UseCases.preview.makeLanguagePickViewModel()) }
        .environment(Router())
}
