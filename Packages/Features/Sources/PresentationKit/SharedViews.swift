import SwiftUI
import Domain
import DesignSystem

/// Khối "chữ + phiên âm + nghĩa" dùng ở nhiều màn (EN / JP / ZH)
public struct LanguageLine: View {
    let language: Language
    let word: String
    let reading: String?
    var onSpeak: (() -> Void)?
    public init(_ language: Language, word: String, reading: String?, onSpeak: (() -> Void)? = nil) {
        self.language = language; self.word = word; self.reading = reading; self.onSpeak = onSpeak
    }
    public var body: some View {
        HStack(spacing: 10) {
            Text(language.code).font(TNFont.ui(12, .bold)).foregroundStyle(language.tone.ink).frame(width: 28, alignment: .leading)
            Text(word).font(TNFont.script(language.script, 17, language == .english ? .semibold : .bold))
            if let reading { Text(reading).font(TNFont.ui(13)).foregroundStyle(TNColor.ink2) }
            Spacer(minLength: 0)
            if let onSpeak {
                Button(action: onSpeak) { Image(.speaker).frame(width: 32, height: 32) }
                    .foregroundStyle(language.tone.ink).accessibilityLabel("Nghe \(word)")
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(language.tone.tint, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// Thanh tiến độ bài tập: nút thoát + thanh + "7/12"
public struct ExerciseProgressHeader: View {
    let value: Double
    let label: String
    let color: Color
    let onClose: () -> Void
    public init(value: Double, label: String, color: Color, onClose: @escaping () -> Void) {
        self.value = value; self.label = label; self.color = color; self.onClose = onClose
    }
    public var body: some View {
        HStack(spacing: 12) {
            TNCircleButton(.close, label: "Thoát", bordered: false, action: onClose)
            TNProgressBar(value, color: color, track: TNColor.line, height: 10)
            Text(label).font(TNFont.ui(14, .semibold)).foregroundStyle(TNColor.ink2)
        }
    }
}

/// Nút loa tròn nhỏ
public struct SpeakButton: View {
    let label: String
    var tint: Color
    var size: CGFloat
    let action: () -> Void
    public init(_ label: String, tint: Color = TNColor.ink2, size: CGFloat = 36, action: @escaping () -> Void) {
        self.label = label; self.tint = tint; self.size = size; self.action = action
    }
    public var body: some View {
        Button(action: action) {
            Image(.speaker).font(.system(size: size * 0.44, weight: .semibold)).foregroundStyle(tint)
                .frame(width: size, height: size).background(TNColor.background, in: Circle())
        }
        .buttonStyle(.plain).accessibilityLabel(label)
    }
}

/// Avatar chữ cái đầu
public struct InitialAvatar: View {
    let initial: String; let tone: TNTone; var size: CGFloat; var inverse: Bool
    public init(_ initial: String, tone: TNTone = .en, size: CGFloat = 34, inverse: Bool = false) {
        self.initial = initial; self.tone = tone; self.size = size; self.inverse = inverse
    }
    public var body: some View {
        Text(initial).font(TNFont.ui(size * 0.4, .bold))
            .foregroundStyle(inverse ? TNColor.onInverse : tone.ink)
            .frame(width: size, height: size)
            .background(inverse ? TNColor.inverse : tone.tint, in: Circle())
            .accessibilityHidden(true)
    }
}
