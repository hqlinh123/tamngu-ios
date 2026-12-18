import SwiftUI
import PresentationKit

public struct GameCard<Art: View>: View {
    public let title: String; public let subtitle: String; public let tone: TNTone; public var plain = false; public var inverse = false
    public let art: Art; public let action: () -> Void
    public init(title: String, subtitle: String, tone: TNTone, plain: Bool = false, inverse: Bool = false, @ViewBuilder art: () -> Art, action: @escaping () -> Void) {
        self.title = title; self.subtitle = subtitle; self.tone = tone; self.plain = plain; self.inverse = inverse; self.art = art(); self.action = action
    }
    public var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                art.frame(height: 32, alignment: .leading)
                Text(title).font(TNFont.ui(15, .bold))
                Text(subtitle).font(TNFont.ui(12)).foregroundStyle(inverse ? TNColor.onInverse : TNColor.ink2).lineLimit(2, reservesSpace: true)
            }
            .foregroundStyle(inverse ? TNColor.onInverse : TNColor.ink)
            .frame(maxWidth: .infinity, alignment: .leading).padding(14)
            .background(inverse ? TNColor.inverse : (plain ? TNColor.surface : tone.tint), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

/// Icon và màu của từng loại trò chơi
func icon(_ k: GameInfo.Kind) -> TNIcon {
    switch k {
    case .triple: return .cards; case .connect: return .link; case .trap: return .alert; case .rain: return .rain
    case .kana: return .headphones; case .radical: return .pen; case .wordle: return .grid; case .typing: return .keyboard
    case .sentence: return .list; case .listen: return .headphones; case .bingo: return .grid; case .versus: return .bolt
    }
}

func tone(_ k: GameInfo.Kind) -> TNTone {
    switch k {
    case .triple, .rain, .typing: return .en
    case .connect, .bingo: return .success
    case .trap, .wordle, .versus: return .warning
    case .kana, .listen: return .ja
    case .radical, .sentence: return .zh
    }
}
