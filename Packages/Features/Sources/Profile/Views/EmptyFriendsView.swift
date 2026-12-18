import SwiftUI
import PresentationKit

public struct EmptyFriendsView: View {
    @Environment(Router.self) private var router
    public init() {}
    public var body: some View {
        VStack(spacing: 16) {
            TNHeader("Bạn bè", onBack: { router.pop() })
            Spacer()
            TNEmptyState(.users, tone: .warning, title: "Học cùng bạn vui hơn", message: "Thêm bạn để so chuỗi ngày, thách đấu 1 vs 1 và cùng lên giải.") {
                VStack(spacing: 10) {
                    Button { router.push(.referral) } label: { TNIconLabel("Mời bạn · cả hai nhận 7 ngày Premium", icon: .gift) }.buttonStyle(.tnPrimary)
                    Button {} label: { TNIconLabel("Tìm theo tên hoặc email", icon: .search) }.buttonStyle(.tnOutline)
                }
                .padding(.top, 8)
            }
            Spacer()
        }
        .padding(.horizontal, 20).padding(.top, 12)
        .tnScreen()
    }
}

#Preview {
    NavigationStack { EmptyFriendsView() }
        .environment(Router())
}
