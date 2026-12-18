import SwiftUI
import PresentationKit

public struct RoleplayView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: RoleplayViewModel
    public init(viewModel: RoleplayViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    TNCircleButton(.back, label: "Quay lại", bordered: false) { router.pop() }
                    TNIconBox(text: "健", font: TNFont.jp(18), tone: .ja, size: 40, radius: 20)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Kenji · chủ quán ramen").font(TNFont.ui(16, .bold))
                        Text("AI đóng vai · Tiếng Nhật N5").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
                    }
                    Spacer()
                    Button("VI") {}.buttonStyle(.tnSmallSoft).accessibilityLabel("Dịch toàn bộ")
                }
                HStack(spacing: 8) {
                    Text("Nhiệm vụ 1/2").bold(); Text("✓ Gọi 1 bát ramen"); Text("○ Hỏi giá").foregroundStyle(TNColor.ink2); Spacer()
                }
                .font(TNFont.ui(13)).foregroundStyle(TNColor.warningInk).padding(.horizontal, 12).padding(.vertical, 8)
                .background(TNColor.warningTint, in: RoundedRectangle(cornerRadius: 12))
            }
            .padding(.horizontal, 16).padding(.vertical, 12).background(TNColor.surface)
            .overlay(alignment: .bottom) { Rectangle().fill(TNColor.line).frame(height: 1) }

            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 12) { ForEach(viewModel.messages) { m in ChatBubble(message: m).id(m.id) } }.padding(16)
                }
                .onChange(of: viewModel.messages.count) { _, _ in withAnimation { proxy.scrollTo(viewModel.messages.last?.id) } }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Gợi ý trả lời").font(TNFont.ui(12, .semibold)).foregroundStyle(TNColor.ink2)
                TNFlowLayout(spacing: 8) {
                    ForEach(viewModel.suggestions, id: \.self) { s in
                        Button(s) { Task { if await viewModel.send(s) == .limitReached { router.present(.aiLimit) } } }
                            .font(TNFont.jp(14, .regular)).foregroundStyle(TNColor.ink)
                            .padding(.horizontal, 12).frame(height: 40)
                            .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 12)).overlay(RoundedRectangle(cornerRadius: 12).stroke(TNColor.lineStrong))
                    }
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 10)
            ChatInputBar(text: $viewModel.input, placeholder: "Nhập bằng tiếng Nhật hoặc tiếng Việt", micColor: TNColor.ja, showCamera: false) {
                Task { if await viewModel.send(viewModel.input) == .limitReached { router.present(.aiLimit) } }
            }
        }
        .tnScreen()
    }
}

#Preview {
    NavigationStack { RoleplayView(viewModel: UseCases.preview.makeRoleplayViewModel()) }
        .environment(Router())
}
