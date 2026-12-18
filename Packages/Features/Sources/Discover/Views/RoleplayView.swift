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
                    TNIconBox(text: viewModel.scenario.glyph, font: TNFont.script(viewModel.scenario.language.script, 18), tone: viewModel.scenario.language.tone, size: 40, radius: 20)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(viewModel.scenario.character).font(TNFont.ui(16, .bold)).lineLimit(1)
                        Text("AI đóng vai · \(viewModel.scenario.language.vietnameseName)").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
                    }
                    Spacer()
                    Menu {
                        ForEach(viewModel.scenarios) { s in Button(s.title) { viewModel.choose(s) } }
                    } label: { Text("Đổi cảnh").font(TNFont.ui(13, .semibold)) }
                    .accessibilityLabel("Đổi tình huống")
                }
                HStack(spacing: 8) {
                    Text("Nhiệm vụ").bold(); Text(viewModel.scenario.goal).foregroundStyle(TNColor.ink2); Spacer()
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

            if viewModel.sending { ProgressView().padding(.bottom, 8) }
            if let e = viewModel.errorMessage { Text(e).font(TNFont.ui(13)).foregroundStyle(TNColor.jaInk).padding(.horizontal, 16).padding(.bottom, 8) }
            if viewModel.needsSignIn { Button("Đăng nhập") { router.authFlow = [.login] }.buttonStyle(.tnSmallSoft).padding(.bottom, 8) }
            ChatInputBar(text: $viewModel.input, placeholder: "Trả lời bằng \(viewModel.scenario.language.vietnameseName.lowercased())", micColor: viewModel.scenario.language.tone.ink, showCamera: false) {
                Task { if await viewModel.send(viewModel.input) == .limitReached { router.present(.aiLimit) } }
            }
        }
        .tnScreen()
        .task { await viewModel.load() }
    }
}

#Preview {
    NavigationStack { RoleplayView(viewModel: UseCases.preview.makeRoleplayViewModel()) }
        .environment(Router())
}
