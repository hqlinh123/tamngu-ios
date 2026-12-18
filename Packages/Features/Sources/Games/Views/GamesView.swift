import SwiftUI
import PresentationKit

public struct GamesView: View {
    @Environment(Router.self) private var router
    public init() {}

    public var body: some View {
        TNScroll {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Trò chơi").font(TNFont.ui(28, .bold))
                    Text("Chơi 5 phút, nhớ thêm 10 từ.").font(TNFont.ui(14)).foregroundStyle(TNColor.ink3)
                }
                Spacer()
                Button("Tất cả 24 trò") { router.push(.gameLibrary) }
                    .font(TNFont.ui(13, .semibold)).foregroundStyle(TNColor.ink)
                    .padding(.horizontal, 12).frame(height: 36).background(TNColor.surface, in: Capsule()).overlay(Capsule().stroke(TNColor.lineStrong))
            }
            Button { router.push(.dailyGames) } label: {
                HStack(spacing: 14) {
                    Image(.sparkle).font(.system(size: 20, weight: .semibold)).foregroundStyle(Color(hex: 0x1E44C4))
                        .frame(width: 44, height: 44).background(.white, in: RoundedRectangle(cornerRadius: 14))
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Hôm nay: 5 ván tạo tự động").font(TNFont.ui(15, .bold))
                        Text("Tạo từ chính từ bạn đang học").font(TNFont.ui(13))
                    }
                    Spacer()
                    Text("2/5").font(TNFont.ui(14, .bold))
                }
                .foregroundStyle(.white).tnCard(TNColor.en, vertical: 14, horizontal: 16)
            }
            .buttonStyle(.plain)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                GameCard(title: "Ghép bộ ba", subtitle: "Tìm 3 thẻ cùng nghĩa ở 3 ngôn ngữ", tone: .en) {
                    HStack(spacing: 4) { mini("EN", TNColor.en, TNFont.ui(11, .bold)); mini("本", TNColor.ja, TNFont.jp(13)); mini("书", TNColor.zh, TNFont.zh(13)) }
                } action: { router.push(.matchGame) }
                GameCard(title: "Bong bóng Kana", subtitle: "Nghe âm, bắn đúng chữ", tone: .ja) {
                    HStack(spacing: 4) { bubble("か", 30); bubble("ナ", 24) }
                } action: { router.push(.gameLibrary) }
                GameCard(title: "Ghép bộ thủ", subtitle: "Lắp bộ thủ thành Hán tự", tone: .zh) {
                    Text("木 + 木 = 林").font(TNFont.zh(22)).foregroundStyle(TNColor.zhInk)
                } action: { router.push(.gameLibrary) }
                GameCard(title: "Đoán từ 5 chữ", subtitle: "Mỗi ngày một từ mới", tone: .warning) {
                    HStack(spacing: 3) {
                        ForEach(Array("TRAIN".enumerated()), id: \.offset) { i, c in
                            Text(String(c)).font(TNFont.ui(13, .bold)).foregroundStyle([0, 4].contains(i) || i == 1 ? .white : TNColor.ink)
                                .frame(width: 24, height: 30)
                                .background(i == 0 || i == 4 ? TNColor.success : (i == 1 ? TNColor.warning : TNColor.surface), in: RoundedRectangle(cornerRadius: 5))
                        }
                    }
                } action: { router.push(.gameLibrary) }
                GameCard(title: "Đua gõ phím", subtitle: "Gõ pinyin, romaji thật nhanh", tone: .neutral, plain: true) {
                    Image(.keyboard).font(.system(size: 26)).foregroundStyle(TNColor.enText)
                } action: { router.push(.gameLibrary) }
                GameCard(title: "Đấu 1 vs 1", subtitle: "Thách đấu bạn bè theo thời gian thực", tone: .neutral, inverse: true) {
                    HStack(spacing: 6) {
                        Image(.bolt).font(.system(size: 22))
                        Text("LIVE").font(TNFont.ui(12, .bold)).foregroundStyle(.white).padding(.horizontal, 8).padding(.vertical, 3).background(TNColor.ja, in: RoundedRectangle(cornerRadius: 6))
                    }
                } action: { router.push(.gameLibrary) }
            }
        }
        .tnScreen()
    }

    private func mini(_ t: String, _ c: Color, _ f: Font) -> some View {
        Text(t).font(f).foregroundStyle(.white).frame(width: 26, height: 32).background(c, in: RoundedRectangle(cornerRadius: 6))
    }
    private func bubble(_ t: String, _ s: CGFloat) -> some View {
        Text(t).font(TNFont.jp(s * 0.5)).foregroundStyle(TNColor.jaInk).frame(width: s, height: s).background(TNColor.surface, in: Circle())
    }
}

#Preview {
    NavigationStack { GamesView() }
        .environment(Router())
}
