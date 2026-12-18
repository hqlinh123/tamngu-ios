import SwiftUI
import PresentationKit

public struct AiTutorView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: AiTutorViewModel
    public init(viewModel: AiTutorViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                TNCircleButton(.back, label: "Quay lại", bordered: false) { router.pop() }
                TNIconBox(.sparkle, tone: .success, size: 40, radius: 20)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Gia sư AI").font(TNFont.ui(16, .bold))
                    Text("Hỏi gì cũng được, bằng tiếng Việt").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
                }
                Spacer()
            }
            .padding(.horizontal, 16).padding(.vertical, 12).background(TNColor.surface)
            .overlay(alignment: .bottom) { Rectangle().fill(TNColor.line).frame(height: 1) }
            ScrollView {
                VStack(spacing: 10) {
                    if viewModel.messages.isEmpty {
                        Text("Chào bạn! Hỏi mình bất cứ điều gì về tiếng Anh, Nhật hay Trung — ngữ pháp, cách dùng từ, hay chụp bài tập để mình giải thích từng câu.")
                            .font(TNFont.ui(14)).padding(.horizontal, 14).padding(.vertical, 12)
                            .background(TNColor.surface, in: UnevenRoundedRectangle(topLeadingRadius: 18, bottomLeadingRadius: 6, bottomTrailingRadius: 18, topTrailingRadius: 18))
                            .frame(maxWidth: 340, alignment: .leading).frame(maxWidth: .infinity, alignment: .leading)
                    }
                    ForEach(viewModel.messages) { m in ChatBubble(message: m) }
                    if viewModel.sending { ProgressView().frame(maxWidth: .infinity, alignment: .leading) }
                    if let e = viewModel.errorMessage { Text(e).font(TNFont.ui(13)).foregroundStyle(TNColor.jaInk).frame(maxWidth: .infinity, alignment: .leading) }
                    if viewModel.needsSignIn { Button("Đăng nhập") { router.authFlow = [.login] }.buttonStyle(.tnSmallSoft).frame(maxWidth: .infinity, alignment: .leading) }
                }
                .padding(16)
            }
            TNFlowLayout(spacing: 8) {
                ForEach(viewModel.suggestions, id: \.self) { s in
                    Button(s) { viewModel.input = s }.font(TNFont.ui(13)).foregroundStyle(TNColor.ink).padding(.horizontal, 12).frame(height: 38)
                        .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 12)).overlay(RoundedRectangle(cornerRadius: 12).stroke(TNColor.lineStrong))
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 10)
            ChatInputBar(text: $viewModel.input, placeholder: "Hỏi về ngữ pháp, từ vựng…", micColor: TNColor.zh, showCamera: true) {
                Task { if await viewModel.ask() == .limitReached { router.present(.aiLimit) } }
            }
        }
        .tnScreen()
    }

}

#Preview {
    NavigationStack { AiTutorView(viewModel: UseCases.preview.makeAiTutorViewModel()) }
        .environment(Router())
}
