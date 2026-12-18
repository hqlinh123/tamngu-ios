import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Bảng màu lấy đúng từ mockup Tam Ngữ (light + dark).
/// Mỗi màu là một cặp (sáng, tối) và tự đổi theo chế độ giao diện.
public enum TNColor {
    // MARK: Nền & chữ
    public static let background = Color(light: 0xF6F5F1, dark: 0x0F1115)
    public static let surface    = Color(light: 0xFFFFFF, dark: 0x1A1D23)
    public static let subtle     = Color(light: 0xF0EEE9, dark: 0x22262C)
    public static let track      = Color(light: 0xEAE8E2, dark: 0x272B32)
    public static let line       = Color(light: 0xE4E2DC, dark: 0x2C3038)
    public static let lineStrong = Color(light: 0xDAD7D0, dark: 0x3A3E47)
    public static let disabled   = Color(light: 0xA9A59C, dark: 0x6A6F79)
    public static let ink        = Color(light: 0x16181D, dark: 0xECEDEF)
    public static let ink2       = Color(light: 0x4A4D55, dark: 0xB5B8C0)
    public static let ink3       = Color(light: 0x5D6068, dark: 0xA3A7B0)
    /// Nền nút chính (đen ở light, trắng ngà ở dark) và chữ trên nó
    public static let inverse    = Color(light: 0x16181D, dark: 0xECEDEF)
    public static let onInverse  = Color(light: 0xFFFFFF, dark: 0x0F1115)
    public static let white      = Color(hex: 0xFFFFFF)

    // MARK: Ngôn ngữ — Anh (xanh dương), Nhật (đỏ son), Trung (xanh ngọc)
    public static let en     = Color(hex: 0x2F5BEA)
    public static let enInk  = Color(light: 0x1E44C4, dark: 0x93ADFF)
    public static let enText = Color(light: 0x2F5BEA, dark: 0x8EA9FF)
    public static let enTint = Color(light: 0xE9EEFD, dark: 0x1C2747)
    public static let enGlow = Color(light: 0xDCE4FC, dark: 0x1C2747)

    public static let ja     = Color(hex: 0xC23A1F)
    public static let jaInk  = Color(light: 0x9E2E17, dark: 0xFF9C85)
    public static let jaTint = Color(light: 0xFDECE8, dark: 0x3A1C16)

    public static let zh     = Color(hex: 0x0F7B62)
    public static let zhInk  = Color(light: 0x0F7B62, dark: 0x4CC7A5)
    public static let zhTint = Color(light: 0xE3F1EC, dark: 0x123A31)

    // MARK: Trạng thái
    public static let success     = Color(hex: 0x1F8A4C)
    public static let successInk  = Color(light: 0x145C33, dark: 0x6FD39A)
    public static let successTint = Color(light: 0xE6F4EA, dark: 0x143524)
    public static let warning     = Color(hex: 0xC9700E)
    public static let warningInk  = Color(light: 0x7A4208, dark: 0xF5B36B)
    public static let warningTint = Color(light: 0xFDF0DF, dark: 0x382814)
    public static let streakInk   = Color(light: 0x9A4A0B, dark: 0xF5B36B)
    public static let streakTint  = Color(light: 0xFFF1E3, dark: 0x3A2612)
    public static let tipInk      = Color(light: 0x5E2C05, dark: 0xF3C9A0)
    public static let tipTint     = Color(light: 0xFFF4E8, dark: 0x2A2016)
    public static let highlight   = Color(light: 0xFFE9D2, dark: 0x4A2E12)
    public static let highlightInk = Color(light: 0x8A3F06, dark: 0xF5B36B)

    /// Nền overlay khi hiện bottom sheet
    public static let scrim = Color(red: 16/255, green: 22/255, blue: 38/255).opacity(0.55)
}

public extension Color {
    /// Màu từ mã hex 0xRRGGBB
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }

    /// Màu tự đổi theo chế độ sáng / tối
    init(light: UInt32, dark: UInt32) {
        #if canImport(UIKit) && !os(watchOS)
        self.init(uiColor: UIColor { trait in
            UIColor(Color(hex: trait.userInterfaceStyle == .dark ? dark : light))
        })
        #else
        self.init(hex: dark)
        #endif
    }
}
