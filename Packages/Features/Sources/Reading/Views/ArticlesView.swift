import SwiftUI
import PresentationKit

public struct ArticlesView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: ArticlesViewModel
    public init(viewModel: ArticlesViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScroll(spacing: 16) {
            TNHeader("Báo tam ngữ", size: 22, onBack: { router.pop() })
            TNFlowLayout(spacing: 8) {
                TNChip("Hợp trình độ", selected: viewModel.filter == nil, height: 38) { viewModel.filter = nil }
                ForEach(Language.allCases) { l in TNChip(l.shortName, selected: viewModel.filter == l, height: 38) { viewModel.filter = l } }
            }
            if let featured = viewModel.articles.first {
                Button { router.push(.reader(id: featured.id)) } label: {
                    VStack(alignment: .leading, spacing: 0) {
                        ZStack(alignment: .bottomLeading) {
                            Rectangle().fill(featured.language.tone.tint)
                            Text(featured.glyph).font(TNFont.jp(190)).foregroundStyle(TNColor.ja.opacity(0.15))
                                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing).offset(x: 10, y: -30).accessibilityHidden(true)
                            Text("\(featured.language.vietnameseName) · \(featured.level)").font(TNFont.ui(12, .semibold)).foregroundStyle(.white)
                                .padding(.horizontal, 10).frame(height: 28).background(featured.language.tone.solid, in: RoundedRectangle(cornerRadius: 8)).padding(16)
                        }
                        .frame(height: 150).clipped()
                        VStack(alignment: .leading, spacing: 4) {
                            Text(featured.title).font(TNFont.jp(19))
                            Text(featured.vietnameseTitle).font(TNFont.ui(15, .semibold))
                            Text("\(featured.minutes) phút đọc · 8 từ mới · có audio").font(TNFont.ui(13)).foregroundStyle(TNColor.ink3).padding(.top, 2)
                        }
                        .padding(16)
                    }
                    .foregroundStyle(TNColor.ink)
                    .background(TNColor.surface)
                    .clipShape(RoundedRectangle(cornerRadius: TNRadius.hero, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            VStack(spacing: 10) {
                ForEach(viewModel.articles.dropFirst()) { a in
                    Button { router.push(.reader(id: a.id)) } label: {
                        HStack(spacing: 12) {
                            TNIconBox(text: a.glyph, font: TNFont.script(a.language.script, a.language == .english ? 20 : 24), tone: a.language.tone, size: 56, radius: 14)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(a.title).font(TNFont.script(a.language.script, 15, .semibold))
                                Text(a.vietnameseTitle).font(TNFont.ui(13)).foregroundStyle(TNColor.ink3)
                                Text("\(a.level) · \(a.minutes) phút").font(TNFont.ui(12, .semibold)).foregroundStyle(a.language.tone.ink)
                            }
                            Spacer()
                        }
                        .foregroundStyle(TNColor.ink).tnCard(padding: 12, radius: 18)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .tnScreen()
        .task(id: viewModel.filter) { await viewModel.load() }
    }
}

#Preview {
    NavigationStack { ArticlesView(viewModel: UseCases.preview.makeArticlesViewModel()) }
        .environment(Router())
}
