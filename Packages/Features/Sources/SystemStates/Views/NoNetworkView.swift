import SwiftUI
import PresentationKit

public struct NoNetworkView: View {
    @Environment(Router.self) private var router
    public var onRetry: () -> Void
    public init(onRetry: @escaping () -> Void = {}) { self.onRetry = onRetry }

    public var body: some View {
        VStack(spacing: 16) {
            Spacer()
            TNEmptyState(.wifiOff, tone: .neutral, title: "Không có kết nối mạng", message: "Bạn vẫn học tiếp được các bài đã tải về máy.") { EmptyView() }
            TNGroup {
                Button { router.push(.lesson) } label: {
                    TNRow("Unit 4 · Bài 3", subtitle: "Đặt phòng khách sạn · 8 phút", leading: { TNIconBox(text: "Aa", tone: .en) },
                          trailing: { Image(.check).foregroundStyle(TNColor.success) })
                }
                .buttonStyle(.plain)
                TNRow("JLPT N5 · Bài 12", subtitle: "Đã tải 64%", leading: { TNIconBox(text: "あ", font: TNFont.jp(16), tone: .ja) },
                      trailing: { Text("64%").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3) })
                Button { router.push(.review) } label: { TNRow("Ôn 24 thẻ đến hạn", subtitle: "Không cần mạng") { TNIconBox(.cards, tone: .zh) } }.buttonStyle(.plain)
            }
            Button(action: onRetry) { TNIconLabel("Thử kết nối lại", icon: .refresh) }.buttonStyle(.tnOutline)
            Spacer()
        }
        .padding(.horizontal, 20)
        .tnScreen()
    }
}

#Preview {
    NavigationStack { NoNetworkView() }
        .environment(Router())
}
