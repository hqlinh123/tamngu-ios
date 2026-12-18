import SwiftUI
import PresentationKit

public struct DayDot: View {
    public enum State { case done, today, future }
    public let label: String; public let state: State
    /// Hôm nay (dù đã học hay chưa) có viền để dễ nhận ra
    public var isToday = false
    public var body: some View {
        Text(label).font(TNFont.ui(11, state == .future ? .regular : .semibold))
            .foregroundStyle(state == .done ? .white : (state == .today ? TNColor.enText : TNColor.ink3))
            .frame(width: 26, height: 26)
            .background(state == .done ? TNColor.en : (state == .today ? TNColor.surface : TNColor.subtle), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(isToday ? (state == .done ? TNColor.enText : TNColor.en) : .clear, lineWidth: 2))
            .accessibilityLabel("\(label), \(state == .done ? "đã học" : isToday ? "hôm nay, chưa học" : state == .future ? "chưa tới" : "không học")")
    }
}

public struct ReviewTile: View {
    public let icon: TNIcon; public let tone: TNTone; public let value: String; public let label: String; public let action: () -> Void
    public var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                TNIconBox(icon, tone: tone, size: 40, radius: 12)
                VStack(alignment: .leading, spacing: 0) {
                    Text(value).font(TNFont.ui(20, .bold))
                    Text(label).font(TNFont.ui(13)).foregroundStyle(TNColor.ink3)
                }
            }
            .tnCard(padding: 16)
        }
        .buttonStyle(.plain)
    }
}

public struct UnitBanner: View {
    public let unit: Int; public let title: String; public let detail: String?; public let locked: Bool
    public var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("UNIT \(unit)").font(TNFont.ui(12, .bold)).tracking(0.6)
                Text(title).font(TNFont.ui(18, .bold))
            }
            Spacer()
            if let detail { Text(detail).font(TNFont.ui(13, .semibold)) }
            if locked { Image(.lock) }
        }
        .foregroundStyle(locked ? TNColor.ink2 : .white)
        .tnCard(locked ? TNColor.track : TNColor.en, vertical: 14, horizontal: 16)
    }
}

public struct PathNode: View {
    public let lesson: Lesson; public let action: () -> Void
    public var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                switch lesson.state {
                case .done: node(64, TNColor.success, Color(hex: 0x145C33), icon: .check, fg: .white)
                case .current: node(80, TNColor.en, Color(hex: 0x1E44C4), icon: .play, fg: .white)
                        .overlay(Circle().stroke(TNColor.enGlow, lineWidth: 8).padding(-8))
                case .reward: rounded
                case .locked: node(64, TNColor.track, TNColor.lineStrong, icon: .lock, fg: TNColor.disabled)
                }
                if lesson.state == .done { Text(lesson.title).font(TNFont.ui(12, .semibold)).foregroundStyle(TNColor.ink2) }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(lesson.title), \(stateLabel)")
    }

    private var stateLabel: String {
        switch lesson.state { case .done: return "đã xong"; case .current: return "đang học"; case .locked: return "đang khoá"; case .reward: return "rương thưởng" }
    }

    private func node(_ s: CGFloat, _ c: Color, _ shadow: Color, icon: TNIcon, fg: Color) -> some View {
        Image(icon).font(.system(size: s * 0.38, weight: .bold)).foregroundStyle(fg)
            .frame(width: s, height: s).background(c, in: Circle())
            .shadow(color: shadow, radius: 0, y: 5)
    }
    private var rounded: some View {
        Image(.gift).font(.system(size: 26, weight: .bold)).foregroundStyle(TNColor.warningInk)
            .frame(width: 64, height: 64).background(TNColor.warningTint, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: Color(hex: 0xE8C9A0), radius: 0, y: 5)
    }
}

public struct NotificationPreview: View {
    public let title: String; public let time: String; public let message: String; public let label: String
    public var body: some View {
        HStack(alignment: .top, spacing: 12) {
            TNLogo(size: 38)
            VStack(alignment: .leading, spacing: 2) {
                HStack { Text(label).font(TNFont.ui(12, .semibold)); Spacer(); Text(time).font(TNFont.ui(12)) }.foregroundStyle(TNColor.ink3)
                Text(title).font(TNFont.ui(14, .bold))
                Text(message).font(TNFont.ui(13)).foregroundStyle(TNColor.ink2)
            }
        }
        .tnCard(vertical: 12, horizontal: 14, radius: 18)
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(TNColor.line))
    }
}

public struct LockNotification<Actions: View>: View {
    public let title: String; public let meta: (String, String); public let message: String; public let actions: Actions
    public init(title: String, meta: (String, String), message: String, @ViewBuilder actions: () -> Actions) {
        self.title = title; self.meta = meta; self.message = message; self.actions = actions()
    }
    public var body: some View {
        VStack(spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                TNLogo(size: 38)
                VStack(alignment: .leading, spacing: 2) {
                    HStack { Text(meta.0).font(TNFont.ui(12, .semibold)); Spacer(); Text(meta.1).font(TNFont.ui(12)) }.foregroundStyle(Color(hex: 0xC3C9D8))
                    Text(title).font(TNFont.ui(15, .bold)).foregroundStyle(.white)
                    Text(message).font(TNFont.ui(14)).foregroundStyle(Color(hex: 0xE3E7F0))
                }
            }
            actions
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(Color(hex: 0x2A3148), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}
