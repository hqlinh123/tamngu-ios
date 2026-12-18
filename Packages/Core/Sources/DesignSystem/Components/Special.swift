import SwiftUI

// MARK: - Logo 3 chấm tròn (xanh dương · đỏ son · xanh ngọc)

public struct TNLogo: View {
    var size: CGFloat
    public init(size: CGFloat = 38) { self.size = size }
    public var body: some View {
        let d = size * 0.4
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.27, style: .continuous).fill(Color.white)
                .overlay(RoundedRectangle(cornerRadius: size * 0.27, style: .continuous).stroke(TNColor.line))
            Circle().fill(TNColor.en).frame(width: d, height: d).offset(x: -size * 0.15, y: -size * 0.12)
            Circle().fill(TNColor.ja).frame(width: d, height: d).offset(x: size * 0.15, y: -size * 0.12)
            Circle().fill(TNColor.zh).frame(width: d, height: d).offset(y: size * 0.16)
        }
        .frame(width: size, height: size)
        .accessibilityLabel("Tam Ngữ")
    }
}

// MARK: - Bố cục xuống dòng (chip, ô chữ…)

public struct TNFlowLayout: Layout {
    var spacing: CGFloat
    var lineSpacing: CGFloat
    var alignment: HorizontalAlignment
    public init(spacing: CGFloat = 8, lineSpacing: CGFloat = 8, alignment: HorizontalAlignment = .leading) {
        self.spacing = spacing; self.lineSpacing = lineSpacing; self.alignment = alignment
    }

    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(maxWidth: proposal.width ?? .infinity, subviews: subviews)
        let h = rows.map(\.height).reduce(0, +) + CGFloat(max(0, rows.count - 1)) * lineSpacing
        let w = rows.map(\.width).max() ?? 0
        return CGSize(width: proposal.width ?? w, height: h)
    }

    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(maxWidth: bounds.width, subviews: subviews) {
            var x: CGFloat
            switch alignment {
            case .center: x = bounds.minX + (bounds.width - row.width) / 2
            case .trailing: x = bounds.maxX - row.width
            default: x = bounds.minX
            }
            for i in row.indices {
                let s = subviews[i].sizeThatFits(.unspecified)
                subviews[i].place(at: CGPoint(x: x, y: y + (row.height - s.height) / 2), proposal: ProposedViewSize(s))
                x += s.width + spacing
            }
            y += row.height + lineSpacing
        }
    }

    private struct Row { var indices: [Int] = []; var width: CGFloat = 0; var height: CGFloat = 0 }

    private func arrange(maxWidth: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = [Row()]
        for (i, v) in subviews.enumerated() {
            let s = v.sizeThatFits(.unspecified)
            let extra = rows[rows.count - 1].indices.isEmpty ? s.width : rows[rows.count - 1].width + spacing + s.width
            if extra > maxWidth && !rows[rows.count - 1].indices.isEmpty {
                rows.append(Row())
            }
            var r = rows[rows.count - 1]
            r.width = r.indices.isEmpty ? s.width : r.width + spacing + s.width
            r.height = max(r.height, s.height)
            r.indices.append(i)
            rows[rows.count - 1] = r
        }
        return rows
    }
}

// MARK: - Furigana / chữ có phiên âm nhỏ phía trên

/// Một đoạn chữ, có thể kèm cách đọc ở trên (ruby)
public struct RubySegment: Hashable, Sendable {
    public let base: String
    public let reading: String?
    public var highlighted: Bool
    public init(_ base: String, _ reading: String? = nil, highlighted: Bool = false) {
        self.base = base; self.reading = reading; self.highlighted = highlighted
    }
}

public struct TNRubyText: View {
    let segments: [RubySegment]
    var size: CGFloat
    var script: TNFont.Script
    var showReading: Bool
    public init(_ segments: [RubySegment], size: CGFloat = 19, script: TNFont.Script = .japanese, showReading: Bool = true) {
        self.segments = segments; self.size = size; self.script = script; self.showReading = showReading
    }
    public var body: some View {
        TNFlowLayout(spacing: 0, lineSpacing: 6) {
            ForEach(Array(segments.enumerated()), id: \.offset) { _, seg in
                VStack(spacing: 0) {
                    Text(showReading ? (seg.reading ?? " ") : " ")
                        .font(TNFont.ui(size * 0.45, .medium)).foregroundStyle(TNColor.ink3)
                    Text(seg.base).font(TNFont.script(script, size, .medium))
                        .padding(.horizontal, seg.highlighted ? 2 : 0)
                        .background(seg.highlighted ? TNColor.highlight : .clear, in: RoundedRectangle(cornerRadius: 4))
                        .overlay(alignment: .bottom) { if seg.highlighted { Rectangle().fill(TNColor.warning).frame(height: 2) } }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(segments.map(\.base).joined())
    }
}

// MARK: - Khung xương mờ khi đang tải

public struct TNSkeleton: View {
    var width: CGFloat?
    var height: CGFloat
    var radius: CGFloat
    @State private var pulse = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    public init(width: CGFloat? = nil, height: CGFloat, radius: CGFloat = 8) { self.width = width; self.height = height; self.radius = radius }
    public var body: some View {
        RoundedRectangle(cornerRadius: radius, style: .continuous).fill(TNColor.track)
            .frame(width: width, height: height)
            .frame(maxWidth: width == nil ? .infinity : nil, alignment: .leading)
            .opacity(pulse ? 0.55 : 1)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 0.9).repeatForever()) { pulse = true }
            }
            .accessibilityHidden(true)
    }
}

// MARK: - Trạng thái trống / lỗi

public struct TNEmptyState<Actions: View>: View {
    let icon: TNIcon
    let tone: TNTone
    let title: String
    let message: String
    let actions: Actions
    public init(_ icon: TNIcon, tone: TNTone, title: String, message: String, @ViewBuilder actions: () -> Actions) {
        self.icon = icon; self.tone = tone; self.title = title; self.message = message; self.actions = actions()
    }
    public var body: some View {
        VStack(spacing: 16) {
            TNIconBox(icon, tone: tone, size: 120, radius: 60)
            VStack(spacing: 8) {
                Text(title).font(TNFont.ui(22, .bold))
                Text(message).font(TNFont.ui(15)).foregroundStyle(TNColor.ink3).multilineTextAlignment(.center).frame(maxWidth: 300)
            }
            actions
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Thẻ mẹo (nền cam nhạt)

public struct TNTipCard: View {
    let text: AttributedString
    public init(_ text: AttributedString) { self.text = text }
    public init(markdown: String) { self.text = (try? AttributedString(markdown: markdown)) ?? AttributedString(markdown) }
    public var body: some View {
        Text(text).font(TNFont.ui(13)).lineSpacing(3).foregroundStyle(TNColor.tipInk).tnCard(TNColor.tipTint, padding: 14, radius: 18)
    }
}

// MARK: - Tab bar 5 mục

public enum TNTab: String, CaseIterable, Hashable, Sendable {
    case learn, vocab, games, discover, progress
    public var title: String {
        switch self {
        case .learn: return "Học"
        case .vocab: return "Từ vựng"
        case .games: return "Trò chơi"
        case .discover: return "Khám phá"
        case .progress: return "Tiến độ"
        }
    }
    public var icon: TNIcon {
        switch self {
        case .learn: return .home
        case .vocab: return .book
        case .games: return .game
        case .discover: return .compass
        case .progress: return .chart
        }
    }
}

public struct TNTabBar: View {
    @Binding var selection: TNTab
    public init(selection: Binding<TNTab>) { self._selection = selection }
    public var body: some View {
        HStack(spacing: 0) {
            ForEach(TNTab.allCases, id: \.self) { tab in
                let on = tab == selection
                Button { selection = tab } label: {
                    VStack(spacing: 3) {
                        Image(tab.icon).font(.system(size: 20, weight: .regular))
                        Text(tab.title).font(TNFont.ui(11, on ? .semibold : .regular))
                    }
                    .foregroundStyle(on ? TNColor.enText : TNColor.ink3)
                    .frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(.horizontal, 4).padding(.top, 6)
        .background(TNColor.surface.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { Rectangle().fill(TNColor.line).frame(height: 1) }
    }
}
