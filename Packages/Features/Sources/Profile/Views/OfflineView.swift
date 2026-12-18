import SwiftUI
import PresentationKit

public struct OfflineView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: OfflineViewModel
    public init(viewModel: OfflineViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScroll {
            TNHeader("Học offline", onBack: { router.pop() })
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    Text(viewModel.sizeLabel).font(TNFont.ui(20, .bold)); Spacer()
                    if let v = viewModel.info?.version { Text("Bản nội dung số \(v)").font(TNFont.ui(13)).foregroundStyle(TNColor.ink3) }
                }
                Text("Toàn bộ khoá học đã nằm sẵn trên máy — học, ôn tập, đọc báo và chơi trò chơi đều không cần mạng. Khi có mạng, app tự tải bản nội dung mới nhất.")
                    .font(TNFont.ui(14)).foregroundStyle(TNColor.ink2)
            }
            .tnCard()
            if let i = viewModel.info {
                TNSectionTitle("Đã có trên máy")
                TNGroup {
                    TNRow("\(i.words) từ vựng", subtitle: "Anh · Nhật · Trung, kèm câu ví dụ", leading: { TNIconBox(text: "Aa", tone: .en) }, trailing: { done })
                    TNRow("\(i.units) chủ đề · \(i.lessons) bài học", subtitle: "Bài tập sinh ngay trên máy", leading: { TNIconBox(text: "あ", font: TNFont.jp(16), tone: .ja) }, trailing: { done })
                    TNRow("\(i.articles) bài đọc tam ngữ", subtitle: "Đọc và nghe đọc không cần mạng", leading: { TNIconBox(text: "中", font: TNFont.zh(16), tone: .zh) }, trailing: { done })
                }
                TNTipCard(markdown: "Cần mạng cho: trò chuyện với AI, đặt lịch giáo viên, đồng bộ tiến độ giữa các máy và bảng xếp hạng.")
            } else {
                ProgressView().frame(maxWidth: .infinity, minHeight: 120)
            }
        }
        .tnScreen()
        .task { await viewModel.load() }
    }
    private var done: some View { Image(.check).font(.system(size: 16, weight: .bold)).foregroundStyle(TNColor.success) }
}

#Preview {
    NavigationStack { OfflineView(viewModel: UseCases.preview.makeOfflineViewModel()) }
        .environment(Router())
}
