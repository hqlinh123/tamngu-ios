import SwiftUI

/// Kiểu chữ theo mockup: Be Vietnam Pro cho giao diện,
/// Noto Sans JP / Noto Sans SC cho chữ Nhật / chữ Trung.
/// Nếu chưa thêm file font vào App/Resources/Fonts, app tự dùng font hệ thống.
public enum TNFont {
    public enum Script { case latin, japanese, chinese }

    public static func ui(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .custom(beVietnam(weight), size: size, relativeTo: textStyle(for: size)).weight(weight)
    }

    public static func jp(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        .custom("NotoSansJP-Bold", size: size, relativeTo: textStyle(for: size)).weight(weight)
    }

    public static func zh(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        .custom("NotoSansSC-Bold", size: size, relativeTo: textStyle(for: size)).weight(weight)
    }

    public static func script(_ script: Script, _ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        switch script {
        case .latin: return ui(size, weight)
        case .japanese: return jp(size, weight)
        case .chinese: return zh(size, weight)
        }
    }

    private static func beVietnam(_ w: Font.Weight) -> String {
        switch w {
        case .bold, .heavy, .black: return "BeVietnamPro-Bold"
        case .semibold: return "BeVietnamPro-SemiBold"
        case .medium: return "BeVietnamPro-Medium"
        default: return "BeVietnamPro-Regular"
        }
    }

    /// Để chữ co giãn theo Dynamic Type
    private static func textStyle(for size: CGFloat) -> Font.TextStyle {
        switch size {
        case ..<12: return .caption2
        case ..<13: return .caption
        case ..<15: return .footnote
        case ..<17: return .callout
        case ..<20: return .body
        case ..<24: return .title3
        case ..<30: return .title2
        default: return .largeTitle
        }
    }
}

/// Bo góc & khoảng cách dùng lặp lại trong mockup
public enum TNRadius {
    public static let chip: CGFloat = 10
    public static let control: CGFloat = 14
    public static let button: CGFloat = 16
    public static let card: CGFloat = 20
    public static let hero: CGFloat = 24
    public static let sheet: CGFloat = 28
}

public enum TNSpace {
    public static let screenH: CGFloat = 20
    public static let screenTop: CGFloat = 12
    public static let gap: CGFloat = 14
    public static let tight: CGFloat = 8
}
