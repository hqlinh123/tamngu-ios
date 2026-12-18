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

/// Bảng kết quả cuối ván
public struct GameResultCard: View {
    public let title: String; public let detail: String; public let onReplay: () -> Void; public let onClose: () -> Void
    public init(title: String, detail: String, onReplay: @escaping () -> Void, onClose: @escaping () -> Void) {
        self.title = title; self.detail = detail; self.onReplay = onReplay; self.onClose = onClose
    }
    public var body: some View {
        VStack(spacing: 12) {
            Text(title).font(TNFont.ui(22, .bold))
            Text(detail).font(TNFont.ui(15)).foregroundStyle(TNColor.ink2).multilineTextAlignment(.center)
            Button("Chơi ván mới", action: onReplay).buttonStyle(.tnPrimary)
            Button("Thoát", action: onClose).buttonStyle(.tnOutline)
        }
        .padding(24)
        .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 24, y: 12)
        .padding(24)
    }
}

/// Ván chưa có đủ từ (nội dung chưa tải)
public struct GameEmptyView: View {
    public let message: String; public let onClose: () -> Void
    public init(message: String, onClose: @escaping () -> Void) { self.message = message; self.onClose = onClose }
    public var body: some View {
        TNEmptyState(.alert, tone: .warning, title: "Chưa đủ nội dung", message: message) {
            Button("Quay lại", action: onClose).buttonStyle(.tnOutline)
        }
    }
}

extension Word {
    /// Chữ hiển thị và cách đọc theo ngôn ngữ (bỏ cách đọc nếu trùng chữ)
    func gameText(_ language: Language) -> (text: String, reading: String?) {
        let text = surface(in: language)
        let r = language == .english ? nil : reading(in: language)
        return (text, r == text ? nil : r)
    }
}
