import SwiftUI
import PresentationKit

public struct OrDivider: View {
    public var body: some View {
        HStack(spacing: 12) {
            Rectangle().fill(TNColor.lineStrong).frame(height: 1)
            Text("hoặc").font(TNFont.ui(13)).foregroundStyle(TNColor.ink3)
            Rectangle().fill(TNColor.lineStrong).frame(height: 1)
        }
    }
}

public struct SocialButton: View {
    public let title: String; public var icon: TNIcon?; public var letter: String?; public let action: () -> Void
    public init(title: String, icon: TNIcon? = nil, letter: String? = nil, action: @escaping () -> Void) {
        self.title = title; self.icon = icon; self.letter = letter; self.action = action
    }
    public var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if let icon { Image(icon) }
                if let letter { Text(letter).font(TNFont.ui(18, .bold)).foregroundStyle(TNColor.enText) }
                Text(title)
            }
        }
        .buttonStyle(TNOutlineButtonStyle(height: 52))
    }
}

public struct CheckboxStyle: ToggleStyle {
    public func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: configuration.isOn ? "checkmark.square.fill" : "square")
                    .font(.system(size: 20)).foregroundStyle(configuration.isOn ? TNColor.en : TNColor.disabled)
                configuration.label.multilineTextAlignment(.leading)
            }
        }
        .buttonStyle(.plain)
    }
}
