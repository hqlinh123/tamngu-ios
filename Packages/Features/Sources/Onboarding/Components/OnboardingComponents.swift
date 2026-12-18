import SwiftUI
import PresentationKit

public struct PageDots: View {
    public let count: Int; public let index: Int
    public var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { i in
                Capsule().fill(i == index ? TNColor.ink : TNColor.lineStrong).frame(width: i == index ? 22 : 8, height: 8)
            }
        }
        .accessibilityElement().accessibilityLabel("Trang \(index + 1) trên \(count)")
    }
}

public struct StepDots: View {
    public let total: Int; public let current: Int
    public var body: some View {
        HStack(spacing: 6) {
            ForEach(1...total, id: \.self) { i in
                Capsule().fill(i <= current ? TNColor.ink : TNColor.lineStrong).frame(width: 24, height: 6)
            }
        }
        .accessibilityElement().accessibilityLabel("Bước \(current) trên \(total)")
    }
}

public struct LanguageCard: View {
    public let language: Language; public let selected: Bool; public let action: () -> Void
    public var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                TNIconBox(text: language.glyph, font: TNFont.script(language.script, language == .english ? 22 : 26),
                          tone: language.tone, size: 52, radius: 16, solid: selected)
                VStack(alignment: .leading, spacing: 3) {
                    Text(language.vietnameseName).font(TNFont.ui(17, .semibold))
                    Text(language.examTracks).font(TNFont.ui(13)).foregroundStyle(TNColor.ink3)
                }
                Spacer()
                ZStack {
                    if selected {
                        Circle().fill(language.tone.solid)
                        Image(.check).font(.system(size: 13, weight: .heavy)).foregroundStyle(.white)
                    } else {
                        Circle().stroke(TNColor.disabled, lineWidth: 2)
                    }
                }
                .frame(width: 26, height: 26)
            }
            .padding(14)
            .background(TNColor.surface, in: RoundedRectangle(cornerRadius: TNRadius.card, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: TNRadius.card, style: .continuous)
                .stroke(selected ? language.tone.solid : TNColor.line, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
