import SwiftUI
import PresentationKit

public struct OfflineView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: OfflineViewModel
    public init(viewModel: OfflineViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScreenWithFooter {
            TNHeader("Học offline", onBack: { router.pop() })
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text("715 MB").font(TNFont.ui(20, .bold)); Spacer()
                    Text("Máy còn trống 12,4 GB").font(TNFont.ui(13)).foregroundStyle(TNColor.ink3)
                }
                GeometryReader { g in
                    HStack(spacing: 0) {
                        TNColor.en.frame(width: g.size.width * 0.17); TNColor.ja.frame(width: g.size.width * 0.48)
                        TNColor.zh.frame(width: g.size.width * 0.06); TNColor.warning.frame(width: g.size.width * 0.29)
                    }
                }
                .frame(height: 10).clipShape(Capsule())
                HStack(spacing: 12) {
                    ForEach([("Anh", TNColor.en), ("Nhật", TNColor.ja), ("Trung", TNColor.zh), ("Podcast", TNColor.warning)], id: \.0) { l in
                        HStack(spacing: 4) { Circle().fill(l.1).frame(width: 8, height: 8); Text(l.0) }
                    }
                }
                .font(TNFont.ui(12)).foregroundStyle(TNColor.ink2)
            }
            .tnCard()
            TNGroup {
                TNRow("Chỉ tải qua Wi-Fi", leading: { TNIconBox(.download, tone: .neutral) }, trailing: { Toggle("Wi-Fi", isOn: $viewModel.wifiOnly).toggleStyle(TNToggleStyle()).labelsHidden() })
                TNRow("Tự tải bài tiếp theo", subtitle: "Luôn có sẵn 3 bài để học", leading: { TNIconBox(.refresh, tone: .neutral) }, trailing: { Toggle("Tự tải", isOn: $viewModel.autoNext).toggleStyle(TNToggleStyle()).labelsHidden() })
            }
            TNSectionTitle("Đã tải")
            TNGroup {
                TNRow("Unit 4 · Du lịch", subtitle: "Tiếng Anh · 120 MB", leading: { TNIconBox(text: "Aa", tone: .en) }, trailing: { done })
                VStack(spacing: 0) {
                    TNRow("JLPT N5 trọn bộ", subtitle: "Đang tải · 64% · 340 MB", leading: { TNIconBox(text: "あ", font: TNFont.jp(16), tone: .ja) },
                          trailing: { Text("64%").font(TNFont.ui(13, .bold)).foregroundStyle(TNColor.jaInk) })
                    TNProgressBar(0.64, color: TNColor.ja, height: 4).padding(.leading, 62).padding(.trailing, 14).padding(.bottom, 12)
                }
                TNRow("Bộ từ HSK 1–2", subtitle: "Tiếng Trung · 45 MB", leading: { TNIconBox(text: "中", font: TNFont.zh(16), tone: .zh) }, trailing: { done })
                TNRow("Podcast song ngữ", subtitle: "5 tập · 210 MB", leading: { TNIconBox(.headphones, tone: .warning) }, trailing: { done })
            }
        } footer: {
            Button {} label: { TNIconLabel("Tải gợi ý cho chuyến đi sắp tới", icon: .download) }.buttonStyle(.tnOutline)
        }
        .tnScreen()
    }
    private var done: some View { Image(.check).font(.system(size: 16, weight: .bold)).foregroundStyle(TNColor.success) }
}

#Preview {
    NavigationStack { OfflineView(viewModel: UseCases.preview.makeOfflineViewModel()) }
        .environment(Router())
}
