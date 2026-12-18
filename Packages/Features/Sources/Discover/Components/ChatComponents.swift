import SwiftUI
import PresentationKit

public struct ChatBubble: View {
    public let message: ChatMessage
    public var body: some View {
        switch message.role {
        case .assistant:
            VStack(alignment: .leading, spacing: 2) {
                Text(message.text).font(TNFont.jp(17, .medium)).lineSpacing(4)
                if let t = message.translation { Text(t).font(TNFont.ui(13)).foregroundStyle(TNColor.ink3) }
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background(TNColor.surface, in: UnevenRoundedRectangle(topLeadingRadius: 18, bottomLeadingRadius: 6, bottomTrailingRadius: 18, topTrailingRadius: 18))
            .frame(maxWidth: 320, alignment: .leading).frame(maxWidth: .infinity, alignment: .leading)
        case .user:
            Text(message.text).font(TNFont.jp(17, .medium)).foregroundStyle(.white)
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(TNColor.en, in: UnevenRoundedRectangle(topLeadingRadius: 18, bottomLeadingRadius: 18, bottomTrailingRadius: 6, topTrailingRadius: 18))
                .frame(maxWidth: .infinity, alignment: .trailing)
        case .correction:
            Text(message.text).font(TNFont.ui(13)).foregroundStyle(TNColor.successInk)
                .padding(.horizontal, 12).padding(.vertical, 10)
                .background(TNColor.successTint, in: RoundedRectangle(cornerRadius: 14))
                .frame(maxWidth: 320, alignment: .trailing).frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
}

public struct ChatInputBar: View {
    @Binding public var text: String
    public let placeholder: String; public let micColor: Color; public let showCamera: Bool; public let onSend: () -> Void
    public var body: some View {
        HStack(spacing: 8) {
            if showCamera { TNCircleButton(.camera, label: "Chụp bài tập", bordered: false, size: 46) {}.background(TNColor.subtle, in: Circle()) }
            TextField(placeholder, text: $text).font(TNFont.ui(14)).padding(.horizontal, 14).frame(height: 46)
                .background(TNColor.background, in: Capsule()).overlay(Capsule().stroke(TNColor.lineStrong)).onSubmit(onSend)
            Button(action: onSend) {
                Image(text.isEmpty ? TNIcon.mic : TNIcon.send).font(.system(size: 20)).foregroundStyle(.white).frame(width: 46, height: 46).background(micColor, in: Circle())
            }
            .buttonStyle(.plain).accessibilityLabel(text.isEmpty ? "Nói" : "Gửi")
        }
        .padding(.horizontal, 16).padding(.vertical, 10).background(TNColor.surface)
        .overlay(alignment: .top) { Rectangle().fill(TNColor.line).frame(height: 1) }
    }
}
