import SwiftUI
import PresentationKit

public struct WelcomeView: View {
    @Environment(Router.self) private var router
    public init() {}

    public var body: some View {
        VStack(spacing: 18) {
            ZStack {
                glyph("Aa", TNColor.en, x: -100, y: -80, angle: -8, font: TNFont.ui(38, .bold))
                glyph("あ", TNColor.ja, x: 10, y: -110, angle: 6, font: TNFont.jp(38))
                glyph("中", TNColor.zh, x: 90, y: 0, angle: -4, font: TNFont.zh(38))
                TNLogo(size: 120).offset(x: -40, y: 60)
            }
            .frame(height: 330)
            .accessibilityHidden(true)

            VStack(spacing: 10) {
                Text("Một app, ba ngôn ngữ").font(TNFont.ui(32, .bold)).multilineTextAlignment(.center)
                Text("Học tiếng Anh, Nhật, Trung cùng lúc. Mỗi ngày 15 phút, AI lo phần còn lại.")
                    .font(TNFont.ui(16)).foregroundStyle(TNColor.ink3).multilineTextAlignment(.center)
            }
            PageDots(count: 3, index: 0)
            Spacer()
            Button("Bắt đầu học") { router.push(.languagePick) }.buttonStyle(.tnPrimary)
            Button("Tôi đã có tài khoản") { router.push(.login) }.buttonStyle(TNOutlineButtonStyle(height: 54))
        }
        .padding(.horizontal, 24).padding(.bottom, 8)
        .tnScreen()
    }

    private func glyph(_ t: String, _ c: Color, x: CGFloat, y: CGFloat, angle: Double, font: Font) -> some View {
        Text(t).font(font).foregroundStyle(.white)
            .frame(width: 92, height: 92)
            .background(c, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .rotationEffect(.degrees(angle)).offset(x: x, y: y)
    }
}

#Preview {
    NavigationStack { WelcomeView() }
        .environment(Router())
}
