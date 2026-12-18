import SwiftUI
import PresentationKit

public struct OptionButton: View {
    public enum State { case idle, selected, correct, wrong, dim }
    public let title: String; public let state: State; public let action: () -> Void
    public var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if state == .correct { Image(.check).font(.system(size: 15, weight: .heavy)) }
                Text(title).font(TNFont.ui(16, state == .correct ? .bold : .medium))
            }
            .foregroundStyle(state == .correct ? TNColor.successInk : (state == .wrong ? TNColor.jaInk : (state == .dim ? TNColor.ink3 : (state == .selected ? TNColor.enInk : TNColor.ink))))
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(state == .correct ? TNColor.successTint : (state == .wrong ? TNColor.jaTint : (state == .selected ? TNColor.enTint : TNColor.surface)),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(state == .correct ? TNColor.success : (state == .wrong ? TNColor.ja : (state == .selected ? TNColor.en : TNColor.line)), lineWidth: 2))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(state == .selected ? .isSelected : [])
    }
}

public struct FeedbackSheet: View {
    public let correct: Bool
    /// Đáp án đúng (hiện khi trả lời sai)
    public let answer: String?
    /// Nghĩa / giải thích thêm
    public let detail: String?
    public let xpText: String?
    public let onNext: () -> Void

    public init(correct: Bool, answer: String? = nil, detail: String? = nil, xpText: String? = nil, onNext: @escaping () -> Void) {
        self.correct = correct; self.answer = answer; self.detail = detail; self.xpText = xpText; self.onNext = onNext
    }
    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(correct ? TNIcon.check : TNIcon.close).font(.system(size: 16, weight: .heavy)).foregroundStyle(.white)
                    .frame(width: 32, height: 32).background(correct ? TNColor.success : TNColor.ja, in: Circle())
                Text(correct ? "Chính xác!" : "Chưa đúng").font(TNFont.ui(20, .bold)).foregroundStyle(correct ? TNColor.successInk : TNColor.jaInk)
                Spacer()
                if let xpText { Text(xpText).font(TNFont.ui(14, .bold)).foregroundStyle(TNColor.successInk) }
            }
            if answer != nil || detail != nil {
                VStack(alignment: .leading, spacing: 2) {
                    if let answer { Text("Đáp án: \(answer)").font(TNFont.ui(15, .semibold)) }
                    if let detail { Text(detail).font(TNFont.ui(14)) }
                }
                .foregroundStyle(TNColor.ink2)
            }
            Button("Tiếp tục", action: onNext).buttonStyle(.tnAccent(correct ? TNColor.success : TNColor.ja))
        }
        .padding(.horizontal, 24).padding(.top, 22).padding(.bottom, 10)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28)
                .fill(correct ? TNColor.successTint : TNColor.jaTint)
                .ignoresSafeArea(edges: .bottom)
        }
        .transition(.move(edge: .bottom))
    }
}

/// Lưới chữ 米 (dọc, ngang, 2 đường chéo)
public struct GuideGrid: Shape {
    public func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY)); p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
        p.move(to: CGPoint(x: r.minX, y: r.midY)); p.addLine(to: CGPoint(x: r.maxX, y: r.midY))
        p.move(to: CGPoint(x: r.minX, y: r.minY)); p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.move(to: CGPoint(x: r.maxX, y: r.minY)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        return p
    }
}

/// Hoa giấy tĩnh — tôn trọng "Giảm chuyển động"
public struct Confetti: View {
    private let pieces: [(CGFloat, CGFloat, CGFloat, Color, Bool)] = [
        (40, 90, 12, TNColor.en, false), (320, 110, 10, TNColor.ja, true), (80, 200, 8, TNColor.zh, true),
        (300, 220, 14, TNColor.warning, false), (190, 70, 10, TNColor.success, false), (30, 300, 10, TNColor.warning, true), (340, 320, 9, TNColor.en, false)]
    public var body: some View {
        GeometryReader { _ in
            ForEach(pieces.indices, id: \.self) { i in
                let p = pieces[i]
                Group {
                    if p.4 { Circle().fill(p.3) } else { RoundedRectangle(cornerRadius: 3).fill(p.3).rotationEffect(.degrees(Double(i * 20))) }
                }
                .frame(width: p.2, height: p.2).position(x: p.0, y: p.1)
            }
        }
    }
}
