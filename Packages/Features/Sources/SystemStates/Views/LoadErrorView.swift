import SwiftUI
import PresentationKit

public struct LoadErrorView: View {
    @Environment(Router.self) private var router
    public let code: String
    public var onRetry: () -> Void
    public init(code: String = "LSN-503", onRetry: @escaping () -> Void = {}) { self.code = code; self.onRetry = onRetry }

    public var body: some View {
        VStack(spacing: 16) {
            HStack { TNCircleButton(.back, label: "Quay lại") { router.pop() }; Spacer() }
            Spacer()
            TNEmptyState(.cloudOff, tone: .ja, title: "Không tải được bài học", message: "Có lỗi từ máy chủ. Tiến độ của bạn vẫn được lưu an toàn.") {
                Text("Mã lỗi: \(code) · \(Date.now.formatted(date: .omitted, time: .shortened))").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
            }
            Button(action: onRetry) { TNIconLabel("Thử lại", icon: .refresh) }.buttonStyle(.tnPrimary)
            Button("Báo lỗi cho đội ngũ") {}.buttonStyle(.tnOutline)
            Spacer()
        }
        .padding(.horizontal, 20).padding(.top, 12)
        .tnScreen()
    }
}

#Preview {
    NavigationStack { LoadErrorView() }
        .environment(Router())
}
