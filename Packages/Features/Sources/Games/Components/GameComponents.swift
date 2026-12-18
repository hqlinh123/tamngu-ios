import SwiftUI
import PresentationKit

public struct GameHeader: View {
    public let title: String; public let time: String; public let onClose: () -> Void
    public var body: some View {
        HStack(spacing: 12) {
            TNCircleButton(.close, label: "Thoát trò chơi", bordered: false, action: onClose)
            Text(title).font(TNFont.ui(16, .semibold)).frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 6) { Image(.clock); Text(time) }.font(TNFont.ui(15, .bold)).padding(.horizontal, 12).frame(height: 36).background(TNColor.surface, in: Capsule())
        }
    }
}

public struct GameStat: View {
    public let label: String; public let value: String; public var tone: TNTone? = nil
    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(label).font(TNFont.ui(12)).foregroundStyle(tone?.ink ?? TNColor.ink3)
            Text(value).font(TNFont.ui(20, .bold)).foregroundStyle(tone?.ink ?? TNColor.ink)
        }
        .tnCard(tone?.tint ?? TNColor.surface, vertical: 10, horizontal: 14, radius: 16)
    }
}
