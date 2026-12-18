import SwiftUI
import PresentationKit

public struct VocabularyView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: VocabularyViewModel
    public init(viewModel: VocabularyViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScroll {
            HStack {
                Text("Từ vựng").font(TNFont.ui(28, .bold))
                Spacer()
                Button { } label: {
                    Image(.plus).font(.system(size: 20, weight: .semibold)).foregroundStyle(TNColor.onInverse)
                        .frame(width: 44, height: 44).background(TNColor.inverse, in: Circle())
                }
                .buttonStyle(.plain).accessibilityLabel("Thêm từ mới")
            }
            TNSearchField("Tìm bằng tiếng Việt, Anh, Nhật, Trung", text: $viewModel.query)
                .onSubmit { router.push(.searchResults(query: viewModel.query)) }

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("MỘT NGHĨA · BA NGÔN NGỮ").font(TNFont.ui(12, .semibold)).tracking(0.6).foregroundStyle(TNColor.ink2)
                    Spacer()
                    Text("Từ của ngày").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
                }
                Button { router.push(.wordDetail(id: viewModel.wordOfDay.id)) } label: {
                    Text(viewModel.wordOfDay.vietnamese).font(TNFont.ui(22, .bold)).foregroundStyle(TNColor.ink)
                }
                .buttonStyle(.plain)
                let w = viewModel.wordOfDay
                LanguageLine(.english, word: w.english, reading: w.ipa) { speak(w.english, .english) }
                LanguageLine(.japanese, word: w.japanese, reading: [w.kana, w.romaji].compactMap { $0 }.joined(separator: " · ")) { speak(w.japanese, .japanese) }
                LanguageLine(.chinese, word: w.chinese, reading: w.pinyin) { speak(w.chinese, .chinese) }
            }
            .tnCard(padding: 16)

            TNSectionTitle("Bộ từ theo chủ đề") {
                Button { router.push(.autoDecks) } label: {
                    HStack(spacing: 4) { Text("∞").font(TNFont.ui(17)); Text("Tự làm mới") }.font(TNFont.ui(14, .semibold)).foregroundStyle(TNColor.enText)
                }
            }
            HStack(spacing: 10) {
                ForEach(Array(viewModel.decks.prefix(3).enumerated()), id: \.element.id) { i, d in
                    VStack(alignment: .leading, spacing: 8) {
                        TNIconBox([TNIcon.plane, .briefcase, .bowl][i % 3], tone: [TNTone.en, .warning, .zh][i % 3], size: 34)
                        Text(d.title).font(TNFont.ui(14, .semibold))
                        Text(d.subtitle).font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
                    }
                    .tnCard(padding: 12, radius: 16)
                }
            }

            TNSectionTitle("Mới lưu gần đây")
            TNGroup {
                ForEach(viewModel.recent) { w in
                    Button { router.push(.wordDetail(id: w.id)) } label: {
                        HStack(spacing: 12) {
                            Circle().fill(w.id == "yoyaku" ? TNColor.ja : TNColor.zh).frame(width: 8, height: 8)
                            Text(w.id == "yoyaku" ? w.japanese : w.chinese).font(w.id == "yoyaku" ? TNFont.jp(16) : TNFont.zh(16))
                            Text(w.id == "yoyaku" ? "\(w.kana ?? "") · \(w.vietnamese)" : "\(w.pinyin ?? "") · \(w.vietnamese)")
                                .font(TNFont.ui(13)).foregroundStyle(TNColor.ink3)
                            Spacer()
                            Text(w.mastery == .mastered ? "Đã thuộc" : "Đang học").font(TNFont.ui(12, .semibold))
                                .foregroundStyle(w.mastery == .mastered ? TNColor.successInk : TNColor.warningInk)
                        }
                        .padding(.horizontal, 14).padding(.vertical, 10).foregroundStyle(TNColor.ink)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .tnScreen()
        .task { await viewModel.load() }
    }

    private func speak(_ t: String, _ l: Language) { Task { await viewModel.speak(t, language: l) } }
}

#Preview {
    NavigationStack { VocabularyView(viewModel: UseCases.preview.makeVocabularyViewModel()) }
        .environment(Router())
}
