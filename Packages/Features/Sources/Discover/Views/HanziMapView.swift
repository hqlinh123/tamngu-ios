import SwiftUI
import PresentationKit

public struct HanziMapView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: HanziMapViewModel
    public init(viewModel: HanziMapViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScroll {
            TNHeader("Bản đồ Hán tự", onBack: { router.pop() })
            switch viewModel.state {
            case .empty:
                TNEmptyState(.alert, tone: .warning, title: "Chưa có chữ Hán", message: "Kho từ chưa có từ tiếng Trung nào.") { EmptyView() }
            case .failed(let m):
                TNEmptyState(.alert, tone: .warning, title: "Không tải được", message: m) {
                    Button("Thử lại") { Task { await viewModel.load() } }.buttonStyle(.tnPrimary)
                }
            default:
                if let c = viewModel.current { detail(c) } else { ProgressView().frame(maxWidth: .infinity, minHeight: 200) }
            }
        }
        .tnScreen()
        .task { await viewModel.load() }
    }

    @ViewBuilder private func detail(_ c: HanziInfo) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(viewModel.picks) { p in
                    Button { viewModel.select(p) } label: {
                        Text(p.character).font(TNFont.zh(20)).frame(width: 44, height: 44)
                            .foregroundStyle(p == c ? .white : TNColor.ink)
                            .background(p == c ? TNColor.zh : TNColor.surface, in: RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(p == c ? .clear : TNColor.line))
                    }
                    .buttonStyle(.plain).accessibilityLabel("Chữ \(p.character)")
                }
            }
        }
        HStack(spacing: 18) {
            Text(c.character).font(TNFont.zh(84)).frame(width: 120, height: 120).background(TNColor.background, in: RoundedRectangle(cornerRadius: 20))
            VStack(alignment: .leading, spacing: 8) {
                if let hv = c.hanViet {
                    Text(hv.uppercased()).font(TNFont.ui(22, .bold)).tracking(1).foregroundStyle(TNColor.warningInk)
                        .padding(.horizontal, 12).padding(.vertical, 4).background(TNColor.warningTint, in: RoundedRectangle(cornerRadius: 10))
                }
                if let py = c.pinyin { (Text("Pinyin ").foregroundStyle(TNColor.ink2) + Text(py).bold().foregroundStyle(TNColor.zhInk)).font(TNFont.ui(14)) }
                if let m = c.meaning { Text(m).font(TNFont.ui(15, .semibold)) }
                Text("Có trong \(c.words.count) từ của khoá học").font(TNFont.ui(13)).foregroundStyle(TNColor.ink2)
            }
        }
        .tnCard()
        TNSectionTitle("Từ có chữ \(c.character)")
        TNGroup {
            ForEach(c.words) { w in
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(w.chinese).font(TNFont.zh(22))
                        if let hv = w.hanViet { Text(hv.uppercased()).font(TNFont.ui(12, .bold)).foregroundStyle(TNColor.warningInk) }
                    }
                    .frame(minWidth: 64, alignment: .leading)
                    Text(w.vietnamese).font(TNFont.ui(14)).foregroundStyle(TNColor.ink2)
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Button { Task { await viewModel.speak(w, .japanese) } } label: {
                            Text(w.japanese + (w.kana.map { $0 == w.japanese ? "" : " · \($0)" } ?? "")).font(TNFont.jp(12, .regular)).foregroundStyle(TNColor.jaInk)
                        }.buttonStyle(.plain).accessibilityHint("Nghe tiếng Nhật")
                        Button { Task { await viewModel.speak(w, .chinese) } } label: {
                            Text(w.pinyin ?? w.chinese).font(TNFont.ui(12)).foregroundStyle(TNColor.zhInk)
                        }.buttonStyle(.plain).accessibilityHint("Nghe tiếng Trung")
                    }
                }
                .padding(.horizontal, 14).padding(.vertical, 10)
            }
        }
        TNTipCard(markdown: "**Mẹo:** đọc âm Hán Việt trước là đoán được nghĩa từ ghép ở cả tiếng Nhật lẫn tiếng Trung.")
    }
}

#Preview {
    NavigationStack { HanziMapView(viewModel: UseCases.preview.makeHanziMapViewModel()) }
        .environment(Router())
}
