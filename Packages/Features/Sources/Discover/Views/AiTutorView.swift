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
                    VStack(alignment: .leading, spacing: 6) {
                        Text("练习 · 第3题").font(TNFont.zh(13))
                        Text("我昨天吃＿＿饺子。").font(TNFont.zh(14, .regular))
                        Capsule().fill(TNColor.track).frame(width: 140, height: 6)
                        Capsule().fill(TNColor.track).frame(width: 100, height: 6)
                        Text("Ảnh chụp bài tập").font(TNFont.ui(11)).foregroundStyle(TNColor.ink3)
                    }
                    .padding(12).frame(width: 200, alignment: .leading)
                    .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 16)).overlay(RoundedRectangle(cornerRadius: 16).stroke(TNColor.line))
                    .frame(maxWidth: .infinity, alignment: .trailing).accessibilityLabel("Ảnh bài tập tiếng Trung")
                    (Text("Sao câu 3 dùng ") + Text("了").font(TNFont.zh(15)) + Text(" mà không dùng ") + Text("过").font(TNFont.zh(15)) + Text(" ạ?"))
                        .font(TNFont.ui(15)).foregroundStyle(.white).padding(.horizontal, 14).padding(.vertical, 10)
                        .background(TNColor.en, in: UnevenRoundedRectangle(topLeadingRadius: 18, bottomLeadingRadius: 18, bottomTrailingRadius: 6, topTrailingRadius: 18))
                        .frame(maxWidth: .infinity, alignment: .trailing)
                    VStack(alignment: .leading, spacing: 8) {
                        (Text("了").font(TNFont.zh(16)) + Text(" nói việc ") + Text("đã xong").bold() + Text(" ở một lúc cụ thể. ") + Text("过").font(TNFont.zh(16)) + Text(" nói về ") + Text("trải nghiệm từng có").bold() + Text("."))
                        example("我昨天吃了饺子。", "Hôm qua tôi đã ăn sủi cảo.", TNColor.zhTint)
                        example("我吃过饺子。", "Tôi từng ăn sủi cảo rồi.", TNColor.subtle)
                        (Text("Câu 3 có \"昨天\" (hôm qua) nên dùng ") + Text("了").font(TNFont.zh(15)) + Text("."))
                    }
                    .font(TNFont.ui(14)).padding(.horizontal, 14).padding(.vertical, 12)
                    .background(TNColor.surface, in: UnevenRoundedRectangle(topLeadingRadius: 18, bottomLeadingRadius: 6, bottomTrailingRadius: 18, topTrailingRadius: 18))
                    .frame(maxWidth: 340, alignment: .leading).frame(maxWidth: .infinity, alignment: .leading)
                    ForEach(viewModel.messages) { m in ChatBubble(message: m) }
                    if viewModel.sending { ProgressView().frame(maxWidth: .infinity, alignment: .leading) }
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

    private func example(_ zh: String, _ vi: String, _ bg: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) { Text(zh).font(TNFont.zh(14)); Text(vi).foregroundStyle(TNColor.ink2) }
            .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 10).padding(.vertical, 8).background(bg, in: RoundedRectangle(cornerRadius: 10))
    }
}

#Preview {
    NavigationStack { AiTutorView(viewModel: UseCases.preview.makeAiTutorViewModel()) }
        .environment(Router())
}
