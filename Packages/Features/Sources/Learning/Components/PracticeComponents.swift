import SwiftUI
import PresentationKit

public struct FlashCard: View {
    public let word: Word; public let onSpeak: () -> Void
    public var body: some View {
        VStack(spacing: 0) {
            HStack {
                TNTag("\(word.partOfSpeech ?? "") · \(word.level ?? "")", tone: .en)
                Spacer()
                SpeakButton("Nghe phát âm", tint: TNColor.enInk, size: 44, action: onSpeak)
            }
            Text(word.english).font(TNFont.ui(38, .bold)).padding(.top, 20)
            Text(word.ipa ?? "").font(TNFont.ui(16)).foregroundStyle(TNColor.ink3).padding(.top, 6)
            Rectangle().fill(TNColor.line).frame(height: 2).padding(.vertical, 20)
                .mask(HStack(spacing: 4) { ForEach(0..<40, id: \.self) { _ in Rectangle().frame(width: 6) } })
            Text(word.vietnamese).font(TNFont.ui(22, .semibold)).foregroundStyle(TNColor.enInk)
            if let ex = word.examples.first {
                VStack(alignment: .leading, spacing: 4) {
                    Text(highlight(ex.text, word.english)).font(TNFont.ui(15)).italic()
                    Text(ex.translation).font(TNFont.ui(14)).foregroundStyle(TNColor.ink3)
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(14)
                .background(TNColor.background, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding(.top, 20)
            }
            Spacer(minLength: 0)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: 440)
        .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(0.08), radius: 12, y: 8)
    }

    private func highlight(_ text: String, _ term: String) -> AttributedString {
        var a = AttributedString(text)
        if let r = a.range(of: term) { a[r].inlinePresentationIntent = .stronglyEmphasized }
        return a
    }
}

public struct Waveform: View {
    public var active: Bool
    private let heights: [CGFloat] = [10, 18, 30, 22, 40, 28, 34, 16, 26, 38, 20, 30, 14, 24, 10, 18, 8]
    public var body: some View {
        HStack(spacing: 4) {
            ForEach(heights.indices, id: \.self) { i in
                Capsule().fill(i >= 2 && i <= 10 ? TNColor.en : TNColor.enGlow).frame(width: 4, height: heights[i] * (active ? 1 : 0.8))
            }
        }
        .accessibilityHidden(true)
    }
}

public struct WordTile: View {
    public let text: String; public let used: Bool; public let action: () -> Void
    public var body: some View {
        Button(action: action) {
            Text(text).font(TNFont.jp(18, .semibold)).foregroundStyle(used ? TNColor.track : TNColor.ink)
                .padding(.horizontal, 14).frame(height: 48)
                .background(used ? TNColor.track : TNColor.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(TNColor.lineStrong))
                .shadow(color: used ? .clear : TNColor.lineStrong, radius: 0, y: 3)
        }
        .buttonStyle(.plain).disabled(used).accessibilityHidden(used)
    }
}
