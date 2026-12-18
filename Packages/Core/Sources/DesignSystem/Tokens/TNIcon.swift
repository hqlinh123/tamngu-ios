import SwiftUI

/// Icon nét mảnh trong mockup ↔ SF Symbols tương ứng.
public enum TNIcon: String, CaseIterable, Sendable {
    case back = "chevron.left", chevron = "chevron.right", close = "xmark"
    case speaker = "speaker.wave.2", mic = "mic", check = "checkmark", bell = "bell"
    case flame = "flame", search = "magnifyingglass", plus = "plus", gear = "gearshape"
    case crown = "crown", download = "arrow.down.to.line", lock = "lock"
    case share = "square.and.arrow.up", wave = "waveform", undo = "arrow.uturn.backward"
    case trash = "trash", addFriend = "person.badge.plus", logout = "rectangle.portrait.and.arrow.right"
    case sparkle = "sparkles", target = "target", camera = "camera", news = "newspaper"
    case headphones = "headphones", users = "person.2", pen = "pencil", phone = "iphone"
    case book = "book", game = "gamecontroller", compass = "safari", chart = "chart.bar"
    case home = "house", cards = "rectangle.on.rectangle", bolt = "bolt", clock = "clock"
    case bulb = "lightbulb", shuffle = "shuffle", trophy = "trophy", keyboard = "keyboard"
    case alert = "exclamationmark.triangle", heart = "heart", heartFill = "heart.fill"
    case link = "link", rain = "cloud.rain", list = "list.bullet", grid = "square.grid.3x3"
    case stopwatch = "stopwatch", moon = "moon", refresh = "arrow.triangle.2.circlepath"
    case plane = "airplane", briefcase = "briefcase", bowl = "fork.knife", eye = "eye"
    case faceID = "faceid", apple = "applelogo", star = "star.fill", video = "video"
    case receipt = "doc.text", qr = "qrcode", card = "creditcard", bank = "building.columns"
    case wallet = "wallet.pass", globe = "globe", gift = "gift", copy = "doc.on.doc"
    case wifiOff = "wifi.slash", cloudOff = "icloud.slash", mail = "envelope"
    case slow = "tortoise", pause = "pause", play = "play.fill", image = "photo"
    case send = "paperplane", textSize = "textformat.size"

    public var image: Image { Image(systemName: rawValue) }
}

public extension Image {
    init(_ icon: TNIcon) { self.init(systemName: icon.rawValue) }
}

/// Bộ màu theo "vai trò" — dùng cho icon box, chip, thẻ…
/// Các feature map ngôn ngữ (Anh/Nhật/Trung) sang tone tương ứng.
public enum TNTone: Sendable {
    case en, ja, zh, success, warning, neutral, streak

    public var tint: Color {
        switch self {
        case .en: return TNColor.enTint
        case .ja: return TNColor.jaTint
        case .zh: return TNColor.zhTint
        case .success: return TNColor.successTint
        case .warning: return TNColor.warningTint
        case .neutral: return TNColor.subtle
        case .streak: return TNColor.streakTint
        }
    }
    public var ink: Color {
        switch self {
        case .en: return TNColor.enInk
        case .ja: return TNColor.jaInk
        case .zh: return TNColor.zhInk
        case .success: return TNColor.successInk
        case .warning: return TNColor.warningInk
        case .neutral: return TNColor.ink2
        case .streak: return TNColor.streakInk
        }
    }
    public var solid: Color {
        switch self {
        case .en: return TNColor.en
        case .ja: return TNColor.ja
        case .zh: return TNColor.zh
        case .success: return TNColor.success
        case .warning: return TNColor.warning
        case .neutral: return TNColor.ink2
        case .streak: return TNColor.warning
        }
    }
}
