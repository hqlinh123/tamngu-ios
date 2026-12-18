import SwiftUI

/// Nút chính cao 54, bo 16 — "Tiếp tục", "Đăng nhập"…
public struct TNPrimaryButtonStyle: ButtonStyle {
    var background: Color
    var foreground: Color
    var height: CGFloat

    public init(background: Color = TNColor.inverse, foreground: Color = TNColor.onInverse, height: CGFloat = 54) {
        self.background = background
        self.foreground = foreground
        self.height = height
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(TNFont.ui(16, .semibold))
            .foregroundStyle(foreground)
            .frame(maxWidth: .infinity, minHeight: height)
            .background(background, in: RoundedRectangle(cornerRadius: TNRadius.button, style: .continuous))
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// Nút viền trắng — "Tôi đã có tài khoản", "Tải gợi ý…"
public struct TNOutlineButtonStyle: ButtonStyle {
    var height: CGFloat
    public init(height: CGFloat = 50) { self.height = height }
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(TNFont.ui(15, .semibold))
            .foregroundStyle(TNColor.ink)
            .frame(maxWidth: .infinity, minHeight: height)
            .background(TNColor.surface, in: RoundedRectangle(cornerRadius: TNRadius.button, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: TNRadius.button, style: .continuous).stroke(TNColor.lineStrong))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

/// Nút nhỏ dạng viên thuốc — "Học", "Chơi", "Làm"
public struct TNSmallButtonStyle: ButtonStyle {
    var filled: Bool
    public init(filled: Bool = true) { self.filled = filled }
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(TNFont.ui(13, .semibold))
            .foregroundStyle(filled ? TNColor.onInverse : TNColor.ink)
            .padding(.horizontal, 14)
            .frame(minHeight: 36)
            .background(filled ? TNColor.inverse : TNColor.subtle, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

public extension ButtonStyle where Self == TNPrimaryButtonStyle {
    static var tnPrimary: TNPrimaryButtonStyle { TNPrimaryButtonStyle() }
    static func tnAccent(_ color: Color, height: CGFloat = 54) -> TNPrimaryButtonStyle {
        TNPrimaryButtonStyle(background: color, foreground: TNColor.white, height: height)
    }
}
public extension ButtonStyle where Self == TNOutlineButtonStyle {
    static var tnOutline: TNOutlineButtonStyle { TNOutlineButtonStyle() }
}
public extension ButtonStyle where Self == TNSmallButtonStyle {
    static var tnSmall: TNSmallButtonStyle { TNSmallButtonStyle() }
    static var tnSmallSoft: TNSmallButtonStyle { TNSmallButtonStyle(filled: false) }
}

/// Nút tròn 44 có viền (nút quay lại, cài đặt, chuông…)
public struct TNCircleButton: View {
    let icon: TNIcon
    let label: String
    var bordered: Bool
    var size: CGFloat
    let action: () -> Void

    public init(_ icon: TNIcon, label: String, bordered: Bool = true, size: CGFloat = 44, action: @escaping () -> Void) {
        self.icon = icon; self.label = label; self.bordered = bordered; self.size = size; self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Image(icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(bordered ? TNColor.ink : TNColor.ink2)
                .frame(width: size, height: size)
                .background(bordered ? TNColor.surface : .clear, in: Circle())
                .overlay(Circle().stroke(bordered ? TNColor.line : .clear))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

/// Nhãn nút có icon phía trước
public struct TNIconLabel: View {
    let icon: TNIcon
    let title: String
    public init(_ title: String, icon: TNIcon) { self.title = title; self.icon = icon }
    public var body: some View {
        HStack(spacing: 8) { Image(icon).font(.system(size: 16, weight: .semibold)); Text(title) }
    }
}
