import SwiftUI
import PresentationKit

public struct HanziMapView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: HanziMapViewModel
    public init(viewModel: HanziMapViewModel) { _viewModel = State(initialValue: viewModel) }
    private let compounds: [(String, String, String, String, String)] = [
        ("大学", "ĐẠI HỌC", "trường đại học", "だいがく", "dàxué"),
        ("学生", "HỌC SINH", "học sinh, sinh viên", "がくせい", "xuésheng"),
        ("学校", "HỌC HIỆU", "trường học", "がっこう", "xuéxiào")]

    public var body: some View {
        TNScroll {
            TNHeader("Bản đồ Hán tự", onBack: { router.pop() })
            HStack(spacing: 18) {
                Text("学").font(TNFont.zh(84)).frame(width: 120, height: 120).background(TNColor.background, in: RoundedRectangle(cornerRadius: 20))
                VStack(alignment: .leading, spacing: 8) {
                    Text("HỌC").font(TNFont.ui(22, .bold)).tracking(1).foregroundStyle(TNColor.warningInk)
                        .padding(.horizontal, 12).padding(.vertical, 4).background(TNColor.warningTint, in: RoundedRectangle(cornerRadius: 10))
                    (Text("Phồn thể ").foregroundStyle(TNColor.ink2) + Text("學").font(TNFont.zh(16))).font(TNFont.ui(13))
                    (Text("Bộ ").foregroundStyle(TNColor.ink2) + Text("子").font(TNFont.zh(13)) + Text(" · 8 nét").foregroundStyle(TNColor.ink2)).font(TNFont.ui(13))
                }
            }
            .tnCard()
            TNGroup {
                reading("Vi", .warning, "học", "Âm Hán Việt — lợi thế của người Việt", nil)
                reading("ZH", .zh, "xué", "Tiếng Trung · thanh 2", .chinese)
                reading("JP", .ja, "ガク · まな(ぶ)", "Tiếng Nhật · âm On · âm Kun", .japanese)
            }
            TNSectionTitle("Từ ghép có chữ 学")
            TNGroup {
                ForEach(compounds, id: \.0) { c in
                    HStack(spacing: 12) {
                        Text(c.0).font(TNFont.zh(22)).frame(width: 56, alignment: .leading)
                        VStack(alignment: .leading, spacing: 0) { Text(c.1).font(TNFont.ui(14, .bold)); Text(c.2).font(TNFont.ui(12)).foregroundStyle(TNColor.ink3) }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) { Text(c.3).font(TNFont.jp(12, .regular)).foregroundStyle(TNColor.jaInk); Text(c.4).font(TNFont.ui(12)).foregroundStyle(TNColor.zhInk) }
                    }
                    .padding(.horizontal, 14).padding(.vertical, 10)
                }
            }
            TNTipCard(markdown: "**Mẹo:** đọc âm Hán Việt trước (đại + học) là đoán được nghĩa từ ghép ở cả tiếng Nhật lẫn tiếng Trung.")
        }
        .tnScreen()
    }

    private func reading(_ code: String, _ tone: TNTone, _ w: String, _ sub: String, _ lang: Language?) -> some View {
        TNRow(w, subtitle: sub, leading: { TNIconBox(text: code, font: TNFont.ui(12, .bold), tone: tone) }, trailing: {
            SpeakButton("Nghe \(w)") { if let lang { Task { await viewModel.speak(lang) } } }
        })
    }
}

#Preview {
    NavigationStack { HanziMapView(viewModel: UseCases.preview.makeHanziMapViewModel()) }
        .environment(Router())
}
