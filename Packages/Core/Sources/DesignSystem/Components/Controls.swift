import SwiftUI

// MARK: - Segmented (nền xám, ô chọn trắng)

public struct TNSegmented<Item: Hashable>: View {
    let items: [Item]
    let title: (Item) -> String
    @Binding var selection: Item
    var height: CGFloat
    var dot: ((Item) -> Color?)?

    public init(_ items: [Item], selection: Binding<Item>, height: CGFloat = 36,
                dot: ((Item) -> Color?)? = nil, title: @escaping (Item) -> String) {
        self.items = items; self._selection = selection; self.height = height; self.dot = dot; self.title = title
    }

    public var body: some View {
        HStack(spacing: 0) {
            ForEach(items, id: \.self) { item in
                let on = item == selection
                Button { withAnimation(.snappy(duration: 0.2)) { selection = item } } label: {
                    HStack(spacing: 6) {
                        if let c = dot?(item) { Circle().fill(c).frame(width: 8, height: 8) }
                        Text(title(item)).font(TNFont.ui(13, on ? .semibold : .regular))
                    }
                    .foregroundStyle(on ? TNColor.ink : TNColor.ink2)
                    .frame(maxWidth: .infinity, minHeight: height)
                    .background(on ? TNColor.surface : .clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .shadow(color: on ? .black.opacity(0.06) : .clear, radius: 2, y: 1)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(3)
        .background(TNColor.track, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

// MARK: - Chip

public struct TNChip: View {
    let title: String
    var selected: Bool
    var dashed: Bool
    var height: CGFloat
    let action: () -> Void
    public init(_ title: String, selected: Bool = false, dashed: Bool = false, height: CGFloat = 36, action: @escaping () -> Void = {}) {
        self.title = title; self.selected = selected; self.dashed = dashed; self.height = height; self.action = action
    }
    public var body: some View {
        Button(action: action) {
            Text(title)
                .font(TNFont.ui(13, selected ? .semibold : .regular))
                .foregroundStyle(selected ? TNColor.onInverse : (dashed ? TNColor.ink2 : TNColor.ink))
                .padding(.horizontal, 14).frame(minHeight: height)
                .background(selected ? TNColor.inverse : TNColor.surface, in: Capsule())
                .overlay(Capsule().stroke(selected ? .clear : (dashed ? TNColor.disabled : TNColor.lineStrong),
                                          style: StrokeStyle(lineWidth: 1, dash: dashed ? [4, 3] : [])))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Nhãn nhỏ màu nhạt ("JLPT N5 · Từ vựng", "Danh từ · B2")
public struct TNTag: View {
    let text: String
    let tone: TNTone
    var icon: TNIcon?
    public init(_ text: String, tone: TNTone, icon: TNIcon? = nil) { self.text = text; self.tone = tone; self.icon = icon }
    public var body: some View {
        HStack(spacing: 6) {
            if let icon { Image(icon).font(.system(size: 12, weight: .bold)) }
            Text(text).font(TNFont.ui(12, .bold))
        }
        .foregroundStyle(tone.ink)
        .padding(.horizontal, 10).frame(height: 28)
        .background(tone.tint, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

// MARK: - Toggle xanh lá như iOS

public struct TNToggleStyle: ToggleStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                Capsule().fill(configuration.isOn ? TNColor.success : TNColor.lineStrong).frame(width: 51, height: 31)
                Circle().fill(.white).frame(width: 27, height: 27).padding(2).shadow(color: .black.opacity(0.2), radius: 1.5, y: 1)
            }
            .animation(.snappy(duration: 0.2), value: configuration.isOn)
        }
        .buttonStyle(.plain)
        .accessibilityElement()
        .accessibilityLabel(Text("Bật tắt"))
        .accessibilityValue(configuration.isOn ? "Bật" : "Tắt")
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Thanh tiến độ & vòng tròn

public struct TNProgressBar: View {
    let value: Double
    var color: Color
    var track: Color
    var height: CGFloat
    public init(_ value: Double, color: Color = TNColor.en, track: Color = TNColor.track, height: CGFloat = 6) {
        self.value = value; self.color = color; self.track = track; self.height = height
    }
    public var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule().fill(color).frame(width: max(0, min(1, value)) * geo.size.width)
            }
        }
        .frame(height: height)
        .accessibilityElement().accessibilityValue("\(Int(value * 100)) phần trăm")
    }
}

public struct TNRing<Center: View>: View {
    let value: Double
    var color: Color
    var size: CGFloat
    var lineWidth: CGFloat
    let center: Center
    public init(_ value: Double, color: Color = TNColor.en, size: CGFloat = 68, lineWidth: CGFloat = 7, @ViewBuilder center: () -> Center) {
        self.value = value; self.color = color; self.size = size; self.lineWidth = lineWidth; self.center = center()
    }
    public var body: some View {
        ZStack {
            Circle().stroke(TNColor.track, lineWidth: lineWidth)
            Circle().trim(from: 0, to: value).stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)).rotationEffect(.degrees(-90))
            center
        }
        .frame(width: size, height: size)
    }
}

/// Ô số liệu nhỏ ("126 phút tuần này")
public struct TNStatTile: View {
    let value: String
    let label: String
    var color: Color
    public init(_ value: String, _ label: String, color: Color = TNColor.ink) { self.value = value; self.label = label; self.color = color }
    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value).font(TNFont.ui(22, .bold)).foregroundStyle(color)
            Text(label).font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
        }
        .tnCard(vertical: 12, horizontal: 12, radius: 16)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Radio

public struct TNRadio: View {
    let on: Bool
    var color: Color
    public init(_ on: Bool, color: Color = TNColor.en) { self.on = on; self.color = color }
    public var body: some View {
        Circle().strokeBorder(on ? color : TNColor.disabled, lineWidth: on ? 7 : 2).frame(width: 22, height: 22)
    }
}

// MARK: - Ô nhập

public struct TNTextField: View {
    let label: String?
    let placeholder: String
    @Binding var text: String
    var secure: Bool
    var focused: Bool
    var height: CGFloat
    public init(_ label: String?, placeholder: String, text: Binding<String>, secure: Bool = false, focused: Bool = false, height: CGFloat = 52) {
        self.label = label; self.placeholder = placeholder; self._text = text; self.secure = secure; self.focused = focused; self.height = height
    }
    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let label { Text(label).font(TNFont.ui(14, .medium)) }
            Group {
                if secure { SecureField(placeholder, text: $text) } else { TextField(placeholder, text: $text) }
            }
            .font(TNFont.ui(16))
            .padding(.horizontal, 16).frame(height: height)
            .background(TNColor.surface, in: RoundedRectangle(cornerRadius: TNRadius.control, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: TNRadius.control, style: .continuous)
                .stroke(focused ? TNColor.en : TNColor.lineStrong, lineWidth: focused ? 2 : 1))
            .accessibilityLabel(label ?? placeholder)
        }
    }
}

public struct TNSearchField: View {
    let placeholder: String
    @Binding var text: String
    var active: Bool
    public init(_ placeholder: String, text: Binding<String>, active: Bool = false) { self.placeholder = placeholder; self._text = text; self.active = active }
    public var body: some View {
        HStack(spacing: 10) {
            Image(.search).foregroundStyle(TNColor.ink3)
            TextField(placeholder, text: $text).font(TNFont.ui(15)).submitLabel(.search)
        }
        .padding(.horizontal, 14).frame(height: 48)
        .background(TNColor.surface, in: RoundedRectangle(cornerRadius: TNRadius.control, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: TNRadius.control, style: .continuous).stroke(active ? TNColor.en : TNColor.lineStrong, lineWidth: active ? 2 : 1))
    }
}
