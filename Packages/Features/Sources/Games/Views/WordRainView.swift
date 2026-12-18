import SwiftUI
import PresentationKit

public struct WordRainView: View {
    @Environment(Router.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var viewModel: WordRainViewModel
    public init(viewModel: WordRainViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                TNCircleButton(.close, label: "Thoát trò chơi", bordered: false) { router.pop() }
                Text("Mưa chữ · Cấp 4").font(TNFont.ui(16, .semibold)).frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 2) {
                    ForEach(0..<3, id: \.self) { i in Image(i < viewModel.lives ? TNIcon.heartFill : TNIcon.heart).foregroundStyle(i < viewModel.lives ? TNColor.ja : TNColor.disabled) }
                }
                .accessibilityLabel("Còn \(viewModel.lives) mạng")
                Text(viewModel.score.formatted()).font(TNFont.ui(14, .bold)).padding(.horizontal, 10).frame(height: 32).background(TNColor.surface, in: Capsule())
            }
            Text("Gõ nghĩa tiếng Việt trước khi chữ chạm đất.").font(TNFont.ui(14)).foregroundStyle(TNColor.ink2)
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 24, style: .continuous).fill(TNColor.surface)
                ForEach(viewModel.drops) { d in
                    Text(d.text).font(TNFont.script(d.language.script, d.language == .english ? 17 : 19))
                        .foregroundStyle(d.language.tone.ink).padding(.horizontal, 12).padding(.vertical, 8)
                        .background(d.language.tone.tint, in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(d.y > 340 ? TNColor.ja : .clear, lineWidth: 2))
                        .offset(x: d.x, y: d.y)
                }
                Text("Combo ×4").font(TNFont.ui(13, .bold)).foregroundStyle(TNColor.warningInk).padding(.horizontal, 10).padding(.vertical, 4)
                    .background(TNColor.warningTint, in: RoundedRectangle(cornerRadius: 10)).frame(maxWidth: .infinity, alignment: .trailing).padding(14)
                Rectangle().fill(TNColor.jaTint).frame(height: 30).frame(maxHeight: .infinity, alignment: .bottom)
                    .overlay(alignment: .top) { Rectangle().stroke(TNColor.ja, style: StrokeStyle(lineWidth: 2, dash: [6, 4])).frame(height: 1).frame(maxHeight: .infinity, alignment: .bottom).offset(y: -30) }
            }
            .frame(height: 470).clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(TNColor.line))
            HStack(spacing: 8) {
                TNTextField(nil, placeholder: "Nghĩa tiếng Việt", text: $viewModel.input, focused: true).onSubmit { viewModel.fire() }
                Button { viewModel.fire() } label: {
                    Image(.send).font(.system(size: 20)).foregroundStyle(.white).frame(width: 52, height: 52).background(TNColor.en, in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain).accessibilityLabel("Bắn")
            }
            Text("Gõ \"con mèo\" để bắn cả 猫 và 猫咪 cùng lúc · ×2 điểm").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3).frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 20).padding(.bottom, 8)
        .tnScreen()
        .task {
            guard !reduceMotion else { return }
            while !Task.isCancelled { try? await Task.sleep(for: .milliseconds(120)); viewModel.tick() }
        }
    }
}

#Preview {
    NavigationStack { WordRainView(viewModel: UseCases.preview.makeWordRainViewModel()) }
        .environment(Router())
}
