import SwiftUI
import PresentationKit

/// Thẻ tra từ khi chạm vào một mảnh câu trong bài đọc
public struct WordPopover: View {
    public let query: String
    public let word: Word?
    public let language: Language
    public let saved: Bool
    public let onSpeak: () -> Void
    public let onClose: () -> Void
    public let onSave: () -> Void

    public init(query: String, word: Word?, language: Language, saved: Bool, onSpeak: @escaping () -> Void, onClose: @escaping () -> Void, onSave: @escaping () -> Void) {
        self.query = query; self.word = word; self.language = language; self.saved = saved
        self.onSpeak = onSpeak; self.onClose = onClose; self.onSave = onSave
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(word?.surface(in: language) ?? query).font(TNFont.script(language.script, 24))
                if let r = word?.reading(in: language) { Text(r).font(TNFont.ui(14)).foregroundStyle(TNColor.ink2) }
                Spacer()
                if word != nil { SpeakButton("Nghe phát âm", tint: language.tone.ink, action: onSpeak) }
                TNCircleButton(.close, label: "Đóng", bordered: false, action: onClose)
            }
            if let word {
                Text(word.vietnamese).font(TNFont.ui(15, .semibold))
                let others = Language.allCases.filter { $0 != language }
                (Text("Cùng nghĩa: ").foregroundStyle(TNColor.ink3)
                 + Text(word.surface(in: others[0])).bold().foregroundStyle(others[0].tone.ink)
                 + Text(" · ").foregroundStyle(TNColor.ink3)
                 + Text(word.surface(in: others[1])).bold().foregroundStyle(others[1].tone.ink))
                    .font(TNFont.ui(13))
                Button(action: onSave) { TNIconLabel(saved ? "Đã lưu vào sổ" : "Lưu vào sổ", icon: saved ? .check : .plus) }
                    .buttonStyle(.tnAccent(language.tone.ink, height: 40)).disabled(saved)
                    .font(TNFont.ui(13, .semibold))
            } else {
                Text("Từ này chưa có trong từ điển của Tam Ngữ.").font(TNFont.ui(14)).foregroundStyle(TNColor.ink3)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(TNColor.line))
        .shadow(color: .black.opacity(0.16), radius: 16, y: 12)
    }
}
