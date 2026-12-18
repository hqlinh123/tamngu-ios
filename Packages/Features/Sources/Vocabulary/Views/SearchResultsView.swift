import SwiftUI
import PresentationKit

public struct SearchResultsView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: SearchResultsViewModel
    public init(viewModel: SearchResultsViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScroll(spacing: 12) {
            HStack(spacing: 10) {
                TNCircleButton(.back, label: "Quay lại", bordered: false) { router.pop() }
                TNSearchField("Tìm từ", text: $viewModel.query, active: true)
            }
            HStack(spacing: 8) {
                ForEach(["Tất cả · \(viewModel.results.count * 2)", "Từ vựng", "Câu ví dụ", "Bài báo"], id: \.self) { f in
                    TNChip(f, selected: f.hasPrefix(viewModel.filter), height: 34) { viewModel.filter = String(f.prefix(while: { $0 != " " })) }
                }
            }
            Text("Kết quả cho \"\(viewModel.query)\" · khớp tiếng Việt").font(TNFont.ui(13)).foregroundStyle(TNColor.ink2)
            TNGroup {
                ForEach(viewModel.results) { w in
                    Button { router.push(.wordDetail(id: w.id)) } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(w.vietnamese).font(TNFont.ui(16, .bold)).foregroundStyle(TNColor.ink)
                            HStack(spacing: 6) {
                                pill(w.english, .en, TNFont.ui(13, .semibold))
                                pill([w.japanese, w.kana].compactMap { $0 }.joined(separator: " "), .ja, TNFont.jp(13, .semibold))
                                pill([w.chinese, w.pinyin].compactMap { $0 }.joined(separator: " "), .zh, TNFont.zh(13, .semibold))
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 14).padding(.vertical, 12)
                    }
                    .buttonStyle(.plain)
                }
            }
            if !viewModel.articleHits.isEmpty {
                TNSectionTitle("Trong bài đọc")
                TNGroup {
                    ForEach(viewModel.articleHits, id: \.article.id) { hit in
                        Button { router.push(.reader(id: hit.article.id)) } label: {
                            TNRow(hit.article.title, subtitle: "“\(hit.snippet.prefix(60))” · \(hit.article.level)") {
                                TNIconBox(text: hit.article.glyph, font: TNFont.script(hit.article.language.script, 16), tone: hit.article.language.tone)
                            }
                            .foregroundStyle(TNColor.ink)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .tnScreen()
        .task(id: viewModel.query) { await viewModel.search() }
    }

    private func pill(_ t: String, _ tone: TNTone, _ f: Font) -> some View {
        Text(t).font(f).foregroundStyle(tone.ink).padding(.horizontal, 8).padding(.vertical, 3)
            .background(tone.tint, in: RoundedRectangle(cornerRadius: 8)).lineLimit(1)
    }
}

#Preview {
    NavigationStack { SearchResultsView(viewModel: UseCases.preview.makeSearchResultsViewModel(query: "ga")) }
        .environment(Router())
}
