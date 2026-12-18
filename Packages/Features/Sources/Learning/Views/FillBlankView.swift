import SwiftUI
import PresentationKit

public struct FillBlankView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: FillBlankViewModel
    public init(viewModel: FillBlankViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScreenWithFooter(spacing: 18) {
            ExerciseProgressHeader(value: 0.8, label: "8/10", color: TNColor.zh) { router.popToRoot() }
            TNTag("ĐIỀN VÀO CHỖ TRỐNG · TIẾNG TRUNG", tone: .zh)
            Text("Chọn từ đúng cho chỗ trống").font(TNFont.ui(22, .bold))
            VStack(alignment: .leading, spacing: 4) {
                (Text("我明天") + Text(" \(viewModel.pick) ").foregroundStyle(TNColor.zhInk).underline(color: TNColor.zh) + Text("去北京。"))
                    .font(TNFont.zh(26, .medium))
                Text("Wǒ míngtiān ___ qù Běijīng.").font(TNFont.ui(14)).foregroundStyle(TNColor.ink3)
                Text("Ngày mai tôi ___ đi Bắc Kinh.").font(TNFont.ui(14)).foregroundStyle(TNColor.ink3)
            }
            .tnCard(padding: 18)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                ForEach(viewModel.options, id: \.0) { o in
                    Button { viewModel.pick = o.0 } label: {
                        VStack(spacing: 2) { Text(o.0).font(TNFont.zh(26)); Text(o.1).font(TNFont.ui(12)).foregroundStyle(TNColor.ink3) }
                            .frame(maxWidth: .infinity, minHeight: 72)
                            .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(viewModel.pick == o.0 ? TNColor.zh : TNColor.lineStrong, lineWidth: viewModel.pick == o.0 ? 3 : 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        } footer: {
            Button("Kiểm tra") { router.push(.shadowing) }.buttonStyle(.tnAccent(TNColor.zh))
        }
        .tnScreen()
    }
}

#Preview {
    NavigationStack { FillBlankView(viewModel: UseCases.preview.makeFillBlankViewModel()) }
        .environment(Router())
}
