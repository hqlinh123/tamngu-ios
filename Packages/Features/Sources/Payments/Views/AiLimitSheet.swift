import SwiftUI
import PresentationKit

public struct AiLimitSheet: View {
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    public init() {}

    public var body: some View {
        VStack(spacing: 14) {
            TNIconBox(.sparkle, tone: .success, size: 64, radius: 20).padding(.top, 8)
            VStack(spacing: 6) {
                Text("Hết 5 lượt AI miễn phí hôm nay").font(TNFont.ui(22, .bold)).multilineTextAlignment(.center)
                Text("Lượt mới sẽ có lúc 00:00. Hoặc chọn một cách bên dưới:").font(TNFont.ui(14)).foregroundStyle(TNColor.ink3).multilineTextAlignment(.center)
            }
            HStack(spacing: 4) { ForEach(0..<5, id: \.self) { _ in Capsule().fill(TNColor.success).frame(height: 6) } }
            option(.crown, title: "Premium · AI không giới hạn", sub: "Đóng vai, gia sư, chấm bài thoải mái", highlighted: true) { dismiss(); router.push(.premium) }
            option(.gift, title: "Mời 1 bạn, nhận thêm 3 lượt", sub: "Bạn của bạn cũng được 7 ngày Premium", highlighted: false) { dismiss(); router.push(.referral) }
            Button("Để mai học tiếp") { dismiss() }.font(TNFont.ui(15, .semibold)).foregroundStyle(TNColor.ink2).frame(height: 44)
        }
        .padding(.horizontal, 20)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(28)
        .presentationBackground(TNColor.surface)
    }

    private func option(_ i: TNIcon, title: String, sub: String, highlighted: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(i).font(.system(size: 18, weight: .semibold)).foregroundStyle(highlighted ? TNColor.warningInk : TNColor.enInk)
                    .frame(width: 40, height: 40).background(highlighted ? Color.white : TNColor.enTint, in: RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 0) { Text(title).font(TNFont.ui(15, .bold)); Text(sub).font(TNFont.ui(12)).foregroundStyle(TNColor.ink2) }
                Spacer()
                TNChevron()
            }
            .foregroundStyle(TNColor.ink).padding(.horizontal, 16).padding(.vertical, 14)
            .background(highlighted ? TNColor.warningTint : TNColor.surface, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(highlighted ? .clear : TNColor.lineStrong))
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    NavigationStack { AiLimitSheet() }
        .environment(Router())
}
