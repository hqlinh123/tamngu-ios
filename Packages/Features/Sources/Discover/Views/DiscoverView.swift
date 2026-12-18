import SwiftUI
import PresentationKit

public struct DiscoverView: View {
    @Environment(Router.self) private var router
    public init() {}

    public var body: some View {
        TNScroll {
            VStack(alignment: .leading, spacing: 4) {
                Text("Khám phá").font(TNFont.ui(28, .bold))
                Text("Những cách học mới, ít giống đi học.").font(TNFont.ui(14)).foregroundStyle(TNColor.ink3)
            }
            Button { router.push(.roleplay) } label: {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) {
                        Text("健").font(TNFont.jp(22)).foregroundStyle(TNColor.ja).frame(width: 52, height: 52).background(.white, in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text("AI ĐÓNG VAI · MỚI").font(TNFont.ui(12, .semibold)).tracking(0.6)
                            Text("Gọi món ở quán ramen Tokyo").font(TNFont.ui(19, .bold))
                            Text("Nói với Kenji, AI sửa lỗi ngay khi bạn nói").font(TNFont.ui(13))
                        }
                    }
                    TNIconLabel("Bắt đầu hội thoại", icon: .play).font(TNFont.ui(14, .semibold)).foregroundStyle(Color(hex: 0x1E44C4))
                        .padding(.horizontal, 16).frame(height: 40).background(.white, in: RoundedRectangle(cornerRadius: 12))
                }
                .foregroundStyle(.white).frame(maxWidth: .infinity, alignment: .leading).padding(18)
                .background(TNColor.en, in: RoundedRectangle(cornerRadius: TNRadius.hero, style: .continuous))
            }
            .buttonStyle(.plain)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                tile(.camera, .en, "Quét đồ vật", "Chụp cái cốc, hiện ngay tên bằng 3 thứ tiếng") { router.push(.handwriting) }
                tile(.news, .ja, "Báo tam ngữ", "Bài đọc ngắn theo trình độ, chạm để tra từ") { router.push(.articles) }
                tile(.headphones, .zh, "Podcast song ngữ", "Nghe thụ động khi đi xe, chạy bộ") {}
                tile(.users, .warning, "Phòng học chung", "Học cùng bạn bè, đếm giờ Pomodoro") { router.push(.friends) }
                tile(.pen, .success, "Nhật ký ngoại ngữ", "Viết 3 câu mỗi tối, AI sửa và giải thích") { router.push(.aiTutor) }
                tile(.phone, .en, "Từ trên màn khoá", "Widget đổi từ mới mỗi lần mở máy") { router.push(.widgets) }
            }
        }
        .tnScreen()
    }

    private func tile(_ i: TNIcon, _ t: TNTone, _ title: String, _ sub: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                TNIconBox(i, tone: t, size: 34)
                Text(title).font(TNFont.ui(15, .bold))
                Text(sub).font(TNFont.ui(12)).lineSpacing(2).foregroundStyle(TNColor.ink2).lineLimit(2, reservesSpace: true)
            }
            .foregroundStyle(TNColor.ink).tnCard(vertical: 12, horizontal: 14)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    NavigationStack { DiscoverView() }
        .environment(Router())
}
