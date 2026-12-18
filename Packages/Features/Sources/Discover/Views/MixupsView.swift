import SwiftUI
import PresentationKit

public struct MixupsView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: MixupsViewModel
    public init(viewModel: MixupsViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScroll {
            TNHeader("Sổ nhầm lẫn chéo", size: 19, onBack: { router.pop() })
            switch viewModel.state {
            case .empty:
                TNEmptyState(.check, tone: .success, title: "Chưa có lần nhầm nào", message: "Chơi Cặp bẫy Nhật – Trung; cặp nào bạn chọn sai sẽ được ghi vào đây để ôn lại.") {
                    Button("Chơi Cặp bẫy") { router.push(.trapGame) }.buttonStyle(.tnPrimary)
                }
            case .failed(let m):
                TNEmptyState(.alert, tone: .warning, title: "Không tải được", message: m) {
                    Button("Thử lại") { Task { await viewModel.load() } }.buttonStyle(.tnPrimary)
                }
            case .loaded:
                VStack(alignment: .leading, spacing: 4) {
                    Text("Bạn đã nhầm \(viewModel.entries.count) cặp chữ giữa tiếng Nhật và tiếng Trung").font(TNFont.ui(15, .bold))
                    Text("Tổng \(viewModel.totalMisses) lần chọn sai trong trò Cặp bẫy").font(TNFont.ui(13)).foregroundStyle(TNColor.ink2).padding(.bottom, 8)
                    Button { router.push(.trapGame) } label: { TNIconLabel("Luyện lại các cặp bẫy", icon: .bolt) }.buttonStyle(.tnAccent(TNColor.en, height: 48))
                }
                .tnCard(TNColor.enTint)
                ForEach(viewModel.entries) { e in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            half("NHẬT", .ja, e.pair.japanese, e.pair.japaneseMeaning, TNFont.jp(22))
                            half("TRUNG", .zh, e.pair.chinese, e.pair.chineseMeaning, TNFont.zh(22))
                        }
                        Text("Nhầm \(e.misses) lần").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
                        if let tip = e.pair.tip, !tip.isEmpty { Text(tip).font(TNFont.ui(13)).foregroundStyle(TNColor.ink2) }
                    }
                    .tnCard(padding: 10)
                }
            default:
                ProgressView().frame(maxWidth: .infinity, minHeight: 200)
            }
        }
        .tnScreen()
        .task { await viewModel.load() }
    }

    private func half(_ l: String, _ t: TNTone, _ w: String, _ m: String, _ f: Font) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(l).font(TNFont.ui(11, .bold)).foregroundStyle(t.ink); Text(w).font(f); Text(m).font(TNFont.ui(13, .semibold)).foregroundStyle(t.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(10).background(t.tint, in: RoundedRectangle(cornerRadius: 14))
    }
}

#Preview {
    NavigationStack { MixupsView(viewModel: UseCases.preview.makeMixupsViewModel()) }
        .environment(Router())
}
