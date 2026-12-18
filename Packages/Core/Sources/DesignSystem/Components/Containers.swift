import SwiftUI

// MARK: - Card

public struct TNCardModifier: ViewModifier {
    var background: Color
    var padding: EdgeInsets
    var radius: CGFloat
    public func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(background, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}

public extension View {
    /// Thẻ trắng bo 20 như mockup
    func tnCard(_ background: Color = TNColor.surface, padding: CGFloat = 14, radius: CGFloat = TNRadius.card) -> some View {
        modifier(TNCardModifier(background: background, padding: EdgeInsets(top: padding, leading: padding, bottom: padding, trailing: padding), radius: radius))
    }
    func tnCard(_ background: Color = TNColor.surface, vertical: CGFloat, horizontal: CGFloat, radius: CGFloat = TNRadius.card) -> some View {
        modifier(TNCardModifier(background: background, padding: EdgeInsets(top: vertical, leading: horizontal, bottom: vertical, trailing: horizontal), radius: radius))
    }
    /// Nền màn hình chuẩn
    func tnScreen() -> some View {
        self.background(TNColor.background.ignoresSafeArea())
            .foregroundStyle(TNColor.ink)
            .toolbar(.hidden, for: .navigationBar)
    }
}

// MARK: - Icon box (ô vuông bo góc chứa icon / chữ)

public struct TNIconBox: View {
    enum Content { case icon(TNIcon), text(String, Font) }
    let content: Content
    let tone: TNTone
    var size: CGFloat
    var radius: CGFloat
    var solid: Bool

    public init(_ icon: TNIcon, tone: TNTone, size: CGFloat = 36, radius: CGFloat = 10, solid: Bool = false) {
        self.content = .icon(icon); self.tone = tone; self.size = size; self.radius = radius; self.solid = solid
    }
    public init(text: String, font: Font? = nil, tone: TNTone, size: CGFloat = 36, radius: CGFloat = 10, solid: Bool = false) {
        self.content = .text(text, font ?? TNFont.ui(size * 0.44, .bold)); self.tone = tone; self.size = size; self.radius = radius; self.solid = solid
    }

    public var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: radius, style: .continuous).fill(solid ? tone.solid : tone.tint)
            switch content {
            case .icon(let i): Image(i).font(.system(size: size * 0.48, weight: .semibold))
            case .text(let t, let f): Text(t).font(f)
            }
        }
        .foregroundStyle(solid ? TNColor.white : tone.ink)
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

// MARK: - Hàng danh sách & nhóm

public struct TNRow<Leading: View, Trailing: View>: View {
    let title: String
    let subtitle: String?
    var titleColor: Color
    let leading: Leading
    let trailing: Trailing

    public init(_ title: String, subtitle: String? = nil, titleColor: Color = TNColor.ink,
                @ViewBuilder leading: () -> Leading, @ViewBuilder trailing: () -> Trailing) {
        self.title = title; self.subtitle = subtitle; self.titleColor = titleColor
        self.leading = leading(); self.trailing = trailing()
    }

    public var body: some View {
        HStack(spacing: 12) {
            leading
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(TNFont.ui(15, .semibold)).foregroundStyle(titleColor)
                if let subtitle { Text(subtitle).font(TNFont.ui(12)).foregroundStyle(TNColor.ink3) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            trailing
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

public extension TNRow where Trailing == TNChevron {
    init(_ title: String, subtitle: String? = nil, titleColor: Color = TNColor.ink, @ViewBuilder leading: () -> Leading) {
        self.init(title, subtitle: subtitle, titleColor: titleColor, leading: leading, trailing: { TNChevron() })
    }
}

public struct TNChevron: View {
    public init() {}
    public var body: some View {
        Image(.chevron).font(.system(size: 14, weight: .semibold)).foregroundStyle(TNColor.disabled)
    }
}

/// Giá trị + mũi tên ở cuối hàng ("Giản thể ›")
public struct TNValueChevron: View {
    let value: String
    public init(_ value: String) { self.value = value }
    public var body: some View {
        HStack(spacing: 6) { Text(value).font(TNFont.ui(14)).foregroundStyle(TNColor.ink2); TNChevron() }
    }
}

/// Nhóm các hàng trong một thẻ trắng, có vạch ngăn
public struct TNGroup<Content: View>: View {
    let content: Content
    public init(@ViewBuilder content: () -> Content) { self.content = content() }
    public var body: some View {
        VStack(spacing: 0) {
            _VariadicView.Tree(TNDividedLayout()) { content }
        }
        .background(TNColor.surface, in: RoundedRectangle(cornerRadius: TNRadius.card, style: .continuous))
    }
}

struct TNDividedLayout: _VariadicView_MultiViewRoot {
    @ViewBuilder
    func body(children: _VariadicView.Children) -> some View {
        let last = children.last?.id
        ForEach(children) { child in
            child
            if child.id != last { Rectangle().fill(TNColor.track).frame(height: 1) }
        }
    }
}

// MARK: - Tiêu đề

public struct TNSectionTitle: View {
    let title: String
    let trailing: AnyView?
    public init(_ title: String) { self.title = title; self.trailing = nil }
    public init<T: View>(_ title: String, @ViewBuilder trailing: () -> T) { self.title = title; self.trailing = AnyView(trailing()) }
    public var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(TNFont.ui(17, .bold)).accessibilityAddTraits(.isHeader)
            Spacer()
            trailing
        }
    }
}

/// Tiêu đề nhóm viết hoa nhỏ trong Cài đặt
public struct TNCaps: View {
    let title: String
    public init(_ title: String) { self.title = title }
    public var body: some View {
        Text(title.uppercased()).font(TNFont.ui(12, .bold)).tracking(0.6).foregroundStyle(TNColor.ink2)
            .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 6)
    }
}

/// Thanh đầu trang: nút quay lại + tiêu đề + phần phải
public struct TNHeader<Trailing: View>: View {
    let title: String
    var size: CGFloat
    var icon: TNIcon
    var bordered: Bool
    let onBack: () -> Void
    let trailing: Trailing

    public init(_ title: String, size: CGFloat = 20, icon: TNIcon = .back, bordered: Bool = true,
                onBack: @escaping () -> Void, @ViewBuilder trailing: () -> Trailing) {
        self.title = title; self.size = size; self.icon = icon; self.bordered = bordered; self.onBack = onBack; self.trailing = trailing()
    }

    public var body: some View {
        HStack(spacing: 12) {
            TNCircleButton(icon, label: icon == .close ? "Đóng" : "Quay lại", bordered: bordered, action: onBack)
            Text(title).font(TNFont.ui(size, .bold)).lineLimit(1).minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, alignment: .leading).accessibilityAddTraits(.isHeader)
            trailing
        }
    }
}

public extension TNHeader where Trailing == EmptyView {
    init(_ title: String, size: CGFloat = 20, icon: TNIcon = .back, bordered: Bool = true, onBack: @escaping () -> Void) {
        self.init(title, size: size, icon: icon, bordered: bordered, onBack: onBack) { EmptyView() }
    }
}

/// Khung cuộn chuẩn cho một màn
public struct TNScroll<Content: View>: View {
    var spacing: CGFloat
    let content: Content
    public init(spacing: CGFloat = TNSpace.gap, @ViewBuilder content: () -> Content) { self.spacing = spacing; self.content = content() }
    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: spacing) { content }
                .padding(.horizontal, TNSpace.screenH)
                .padding(.top, TNSpace.screenTop)
                .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
    }
}

/// Màn có nội dung trên + vùng nút cố định dưới cùng
public struct TNScreenWithFooter<Content: View, Footer: View>: View {
    var spacing: CGFloat
    let content: Content
    let footer: Footer
    public init(spacing: CGFloat = TNSpace.gap, @ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer) {
        self.spacing = spacing; self.content = content(); self.footer = footer()
    }
    public var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: spacing) { content }
                    .padding(.horizontal, TNSpace.screenH).padding(.top, TNSpace.screenTop).padding(.bottom, 16)
            }
            .scrollIndicators(.hidden)
            VStack(spacing: 10) { footer }
                .padding(.horizontal, TNSpace.screenH).padding(.bottom, 8).padding(.top, 8)
        }
    }
}
