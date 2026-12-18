import SwiftUI
import PresentationKit

public struct LockScreenPreviewView: View {
    @Environment(Router.self) private var router
    public init() {}
    public var body: some View {
        ZStack {
            Color(hex: 0x101626).ignoresSafeArea()
            Text("Aa").font(.system(size: 220, weight: .bold)).foregroundStyle(Color(hex: 0x1A2236)).offset(x: -110, y: 40)
            Text("あ").font(TNFont.jp(240)).foregroundStyle(Color(hex: 0x1C2135)).offset(x: 120, y: 200)
            VStack(spacing: 0) {
                Text("Thứ Năm, 17 tháng 12").font(TNFont.ui(18, .semibold)).foregroundStyle(Color(hex: 0xD9DEEA))
                Text("19:58").font(.system(size: 88, weight: .semibold)).foregroundStyle(.white)
                VStack(spacing: 8) {
                    LockNotification(title: "Đến giờ học rồi!", meta: ("TAM NGỮ", "bây giờ"),
                                     message: "Bài 3 · Đặt phòng khách sạn · 8 phút. Học xong là đạt mục tiêu hôm nay.") {
                        HStack(spacing: 8) {
                            Button("Học ngay") { router.push(.lesson) }.buttonStyle(TNPrimaryButtonStyle(background: .white, foreground: Color(hex: 0x101626), height: 40))
                            Button("Nhắc sau 30 phút") {}.buttonStyle(TNPrimaryButtonStyle(background: Color(hex: 0x3A4260), foreground: .white, height: 40))
                        }
                    }
                    LockNotification(title: "駅 (えき) · nhà ga", meta: ("TAM NGỮ · TỪ MỚI", "12 phút trước"), message: "station · 车站 chēzhàn") { EmptyView() }
                    Button { router.push(.review) } label: {
                        LockNotification(title: "24 thẻ sắp quên", meta: ("TAM NGỮ · ÔN TẬP", "1 giờ trước"), message: "Ôn 6 phút bây giờ để nhớ lâu hơn.") { EmptyView() }
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 36)
                Spacer()
            }
            .padding(.horizontal, 14).padding(.top, 20)
        }
        .toolbar(.hidden, for: .navigationBar)
        .onTapGesture(count: 2) { router.pop() }
    }
}

#Preview {
    NavigationStack { LockScreenPreviewView() }
        .environment(Router())
}
