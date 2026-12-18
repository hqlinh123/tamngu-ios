import SwiftUI

/// Giao diện app người dùng chọn trong Cài đặt. Mặc định: Tối.
public enum TNAppearance: String, CaseIterable, Identifiable, Sendable {
    case dark, light, system

    /// Khoá lưu trong UserDefaults (dùng với @AppStorage)
    public static let storageKey = "tn.appearance"
    public static let `default` = TNAppearance.dark

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .dark: "Tối"
        case .light: "Sáng"
        case .system: "Theo hệ thống"
        }
    }

    /// nil = theo cài đặt của iPhone
    public var colorScheme: ColorScheme? {
        switch self {
        case .dark: .dark
        case .light: .light
        case .system: nil
        }
    }
}
