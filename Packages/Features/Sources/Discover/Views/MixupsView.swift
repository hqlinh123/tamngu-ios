import SwiftUI
import PresentationKit

public struct MixupsView: View {
    @Environment(Router.self) private var router
    public init() {}
    private let pairs: [(String, String, String, String, String)] = [
        ("勉強", "học tập", "勉强", "miễn cưỡng", "Nhầm 4 lần · gần nhất hôm qua"),
        ("走る", "chạy", "走", "đi bộ", "Nhầm 2 lần"),
        ("手紙", "lá thư", "手纸", "giấy vệ sinh", "Nhầm 1 lần · trong trò Cặp bẫy")]

    public var body: some View {
        TNScroll {
            TNHeader("Sổ nhầm lẫn chéo", size: 19, onBack: { router.pop() })
            VStack(alignment: .leading, spacing: 4) {
                Text("AI phát hiện 4 kiểu bạn hay nhầm giữa các ngôn ngữ").font(TNFont.ui(15, .bold))
                Text("Dựa trên bài làm 30 ngày qua").font(TNFont.ui(13)).foregroundStyle(TNColor.ink2).padding(.bottom, 8)
                Button { router.push(.review) } label: { TNIconLabel("Luyện 5 phút cho các lỗi này", icon: .bolt) }.buttonStyle(.tnAccent(TNColor.en, height: 48))
            }
            .tnCard(TNColor.enTint)
            ForEach(pairs, id: \.0) { p in
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) { half("NHẬT", .ja, p.0, p.1, TNFont.jp(22)); half("TRUNG", .zh, p.2, p.3, TNFont.zh(22)) }
                    Text(p.4).font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
                }
                .tnCard(padding: 10)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("Trật tự câu kiểu Trung trong câu Nhật").font(TNFont.ui(14, .bold))
                (Text("私は食べる寿司").strikethrough().foregroundStyle(TNColor.jaInk) + Text(" → ") + Text("私は寿司を食べる").bold().foregroundStyle(TNColor.successInk))
                    .font(TNFont.jp(15, .regular))
                Text("Tiếng Nhật đặt động từ ở cuối câu · nhầm 3 lần").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
            }
            .tnCard(padding: 12)
        }
        .tnScreen()
    }

    private func half(_ l: String, _ t: TNTone, _ w: String, _ m: String, _ f: Font) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(l).font(TNFont.ui(11, .bold)).foregroundStyle(t.ink); Text(w).font(f); Text(m).font(TNFont.ui(13, .semibold)).foregroundStyle(t.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(10).background(t.tint, in: RoundedRectangle(cornerRadius: 14))
    }
}

#Preview {
    NavigationStack { MixupsView() }
        .environment(Router())
}
