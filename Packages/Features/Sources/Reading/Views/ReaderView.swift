import SwiftUI
import PresentationKit

public struct ReaderView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: ReaderViewModel
    public init(viewModel: ReaderViewModel) { _viewModel = State(initialValue: viewModel) }

    private var lang: Language { viewModel.article?.language ?? .english }

    public var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 14) {
                TNHeader(viewModel.article.map { "Đọc báo · \($0.level)" } ?? "Đọc báo", size: 15, onBack: { router.pop() }) { EmptyView() }
                HStack(spacing: 10) {
                    TNSegmented(ReaderViewModel.Mode.allCases, selection: $viewModel.mode) { viewModel.label(for: $0) }
                    if lang != .english {
                        Toggle(isOn: $viewModel.showReading) { Text(lang == .japanese ? "ふりがな" : "Pinyin").font(TNFont.script(lang.script, 13, .semibold)) }
                            .toggleStyle(.button).tint(lang.tone.ink)
                            .accessibilityLabel(lang == .japanese ? "Hiện cách đọc" : "Hiện pinyin")
                    }
                }
            }
            .padding(.horizontal, 20).padding(.top, 12)

            switch viewModel.state {
            case .failed(let message):
                TNEmptyState(.alert, tone: .warning, title: "Không mở được bài đọc", message: message) {
                    Button("Thử lại") { Task { await viewModel.load() } }.buttonStyle(.tnPrimary)
                }
                .frame(maxHeight: .infinity)
            default:
                if let article = viewModel.article { content(article) } else { ProgressView().frame(maxHeight: .infinity) }
            }

            player
        }
        .tnScreen()
        .task { await viewModel.load() }
    }

    private func content(_ article: Article) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                if viewModel.mode != .vietnamese {
                    Text(article.title).font(TNFont.script(lang.script, 26, .bold))
                }
                Text(article.vietnameseTitle).font(TNFont.ui(viewModel.mode == .vietnamese ? 24 : 14, viewModel.mode == .vietnamese ? .bold : .regular))
                    .foregroundStyle(viewModel.mode == .vietnamese ? TNColor.ink : TNColor.ink3)
                ForEach(Array(article.paragraphs.enumerated()), id: \.offset) { i, p in
                    paragraph(p, playing: viewModel.playingIndex == i).padding(.top, 12)
                }
            }
            .padding(.horizontal, 24).padding(.vertical, 22)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .overlay(alignment: .bottom) {
            if let w = viewModel.selected {
                WordPopover(query: w, word: viewModel.lookup, language: lang, saved: viewModel.saved,
                            onSpeak: { Task { await viewModel.speakLookup() } }, onClose: { viewModel.closeLookup() },
                            onSave: { Task { await viewModel.saveSelectedWord() } })
                    .padding(.horizontal, 20).padding(.bottom, 12)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.snappy, value: viewModel.selected)
    }

    @ViewBuilder private func paragraph(_ s: Sentence, playing: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if viewModel.mode != .vietnamese {
                TNFlowLayout(spacing: lang == .english ? 5 : 0, lineSpacing: 4) {
                    ForEach(Array(viewModel.tokens(s).enumerated()), id: \.offset) { _, token in
                        Text(token).font(TNFont.script(lang.script, 19))
                            .foregroundStyle(viewModel.selected.map { token.contains($0) } == true ? lang.tone.ink : TNColor.ink)
                            .onTapGesture { Task { await viewModel.select(token) } }
                            .accessibilityAddTraits(.isButton).accessibilityHint("Tra từ")
                    }
                }
                if viewModel.showReading, let r = s.reading, lang != .english {
                    Text(r).font(TNFont.script(lang.script, 13)).foregroundStyle(TNColor.ink3)
                }
            }
            if viewModel.mode != .original { Text(s.vietnamese).font(TNFont.ui(viewModel.mode == .vietnamese ? 17 : 14)).foregroundStyle(viewModel.mode == .vietnamese ? TNColor.ink : TNColor.ink3) }
        }
        .padding(8)
        .background(playing ? lang.tone.tint : .clear, in: RoundedRectangle(cornerRadius: 12))
    }

    private var player: some View {
        HStack(spacing: 12) {
            Button { viewModel.togglePlayback() } label: {
                Image(viewModel.playingIndex != nil ? TNIcon.pause : TNIcon.play).font(.system(size: 18, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 44, height: 44).background(lang.tone.ink, in: Circle())
            }
            .buttonStyle(.plain).accessibilityLabel(viewModel.playingIndex != nil ? "Dừng đọc" : "Nghe đọc bài")
            VStack(alignment: .leading, spacing: 6) {
                Text("Nghe đọc cả bài").font(TNFont.ui(13, .semibold))
                TNProgressBar(viewModel.progress, color: lang.tone.ink, height: 4)
            }
            Button(viewModel.slow ? "0.6×" : "1×") { viewModel.slow.toggle() }.buttonStyle(.tnSmallSoft)
                .accessibilityLabel(viewModel.slow ? "Đang đọc chậm" : "Tốc độ thường")
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(TNColor.line))
        .padding(.horizontal, 16).padding(.bottom, 8)
        .disabled(viewModel.article == nil)
    }
}

#Preview {
    NavigationStack { ReaderView(viewModel: UseCases.preview.makeReaderViewModel(id: "hanoi-morning")) }
        .environment(Router())
}
