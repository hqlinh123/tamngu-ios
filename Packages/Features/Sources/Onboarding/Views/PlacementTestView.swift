import SwiftUI
import PresentationKit

public struct PlacementTestView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: PlacementTestViewModel
    public init(viewModel: PlacementTestViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScreenWithFooter {
            TNHeader("Kiểm tra trình độ", size: 18, icon: .close, bordered: false, onBack: { router.pop() }) {
                Text("Câu \(viewModel.questionIndex)").font(TNFont.ui(14, .semibold)).foregroundStyle(TNColor.ink2)
            }
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Ước tính hiện tại: \(viewModel.levels[viewModel.estimate])").font(TNFont.ui(14, .bold))
                    Spacer()
                    Text("Tiếng Nhật").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
                }
                HStack(spacing: 6) {
                    ForEach(viewModel.levels.indices, id: \.self) { i in
                        VStack(spacing: 6) {
                            Capsule().fill(i <= viewModel.estimate ? TNColor.ja : TNColor.track).frame(height: 8)
                            Text(viewModel.levels[i]).font(TNFont.ui(12, i == viewModel.estimate ? .bold : .regular))
                                .foregroundStyle(i == viewModel.estimate ? TNColor.jaInk : TNColor.ink3)
                        }
                    }
                }
                Text("Độ khó tự điều chỉnh theo câu trả lời · khoảng 15 câu nữa").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
            }
            .tnCard()
            VStack(alignment: .leading, spacing: 12) {
                TNTag("NGỮ PHÁP · ĐỌC HIỂU", tone: .ja)
                Text("Chọn từ đúng điền vào chỗ trống").font(TNFont.ui(21, .bold))
            }
            VStack(alignment: .leading, spacing: 6) {
                TNRubyText([.init("昨日", "きのう"), .init("、"), .init("友達", "ともだち"), .init("と"), .init("映画", "えいが"), .init("を"),
                            .init(viewModel.choice ?? "＿＿＿", highlighted: true), .init("。")], size: 22)
                Text("Hôm qua, tôi ___ phim với bạn.").font(TNFont.ui(13)).foregroundStyle(TNColor.ink3)
            }
            .tnCard(padding: 18)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                ForEach(viewModel.options, id: \.self) { o in
                    Button { viewModel.choice = o } label: {
                        Text(o).font(TNFont.jp(20)).frame(maxWidth: .infinity, minHeight: 60)
                            .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(viewModel.choice == o ? TNColor.en : TNColor.lineStrong, lineWidth: viewModel.choice == o ? 3 : 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        } footer: {
            HStack(spacing: 10) {
                Button("Tôi không biết") { viewModel.skip() }.buttonStyle(TNOutlineButtonStyle(height: 54))
                Button("Kiểm tra") { viewModel.check() }.buttonStyle(.tnPrimary)
            }
        }
        .tnScreen()
    }
}

#Preview {
    NavigationStack { PlacementTestView(viewModel: UseCases.preview.makePlacementTestViewModel()) }
        .environment(Router())
}
