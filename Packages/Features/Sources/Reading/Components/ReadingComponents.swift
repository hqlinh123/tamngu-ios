import SwiftUI
import PresentationKit

public struct WordPopover: View {
    public let word: String; public let onClose: () -> Void; public let onSave: () -> Void
    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(word).font(TNFont.jp(24))
                Text("いちば · ichiba").font(TNFont.ui(14)).foregroundStyle(TNColor.ink2)
                Spacer()
                SpeakButton("Nghe ichiba", tint: TNColor.jaInk) {}
            }
            Text("chợ, khu chợ").font(TNFont.ui(15, .semibold))
            (Text("Cùng nghĩa: ").foregroundStyle(TNColor.ink3) + Text("market").bold().foregroundStyle(TNColor.enInk)
             + Text(" · ").foregroundStyle(TNColor.ink3) + Text("市场 shìchǎng").bold().foregroundStyle(TNColor.zhInk))
                .font(TNFont.ui(13))
            HStack(spacing: 8) {
                Button(action: onSave) { TNIconLabel("Lưu vào sổ", icon: .plus) }.buttonStyle(.tnAccent(TNColor.ja, height: 40))
                Button("Xem Hán tự", action: onClose).buttonStyle(TNPrimaryButtonStyle(background: TNColor.background, foreground: TNColor.ink, height: 40))
            }
            .font(TNFont.ui(13, .semibold))
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(TNColor.line))
        .shadow(color: .black.opacity(0.16), radius: 16, y: 12)
    }
}
