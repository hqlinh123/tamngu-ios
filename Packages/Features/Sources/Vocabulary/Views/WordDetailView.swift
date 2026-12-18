import SwiftUI
import PresentationKit

public struct WordDetailView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: WordDetailViewModel
    public init(viewModel: WordDetailViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScreenWithFooter {
            HStack {
                TNCircleButton(.back, label: "Quay lại") { router.pop() }
                Spacer()
                Button { Task { await viewModel.toggleSaved() } } label: {
                    TNIconLabel(viewModel.saved ? "Đã lưu" : "Lưu", icon: viewModel.saved ? .check : .plus).font(TNFont.ui(14, .bold))
                        .foregroundStyle(viewModel.saved ? TNColor.successInk : TNColor.ink)
                        .padding(.horizontal, 14).frame(height: 44)
                        .background(viewModel.saved ? TNColor.successTint : TNColor.surface, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 12) {
                    Text(viewModel.word.english).font(TNFont.ui(38, .bold))
                    Button { Task { await viewModel.speak(viewModel.word.english, language: .english) } } label: {
                        Image(.speaker).font(.system(size: 18, weight: .semibold)).foregroundStyle(.white)
                            .frame(width: 44, height: 44).background(TNColor.en, in: Circle())
                    }
                    .buttonStyle(.plain).accessibilityLabel("Nghe \(viewModel.word.english)")
                }
                Text([viewModel.word.ipa, viewModel.word.partOfSpeech, viewModel.word.level].compactMap { $0 }.joined(separator: " · ")).font(TNFont.ui(16)).foregroundStyle(TNColor.ink3)
                Text(viewModel.word.vietnamese).font(TNFont.ui(22, .semibold)).foregroundStyle(TNColor.enInk).padding(.top, 6)
            }
            TNGroup {
                equivalent("JP", .ja, viewModel.word.japanese, "\(viewModel.word.kana ?? "") · \(viewModel.word.romaji ?? "")", font: TNFont.jp(18), lang: .japanese)
                equivalent("ZH", .zh, viewModel.word.chinese, viewModel.word.pinyin ?? "", font: TNFont.zh(18), lang: .chinese)
                if let hv = viewModel.word.hanViet, !hv.isEmpty { equivalent("Vi", .warning, hv, "Âm Hán Việt của \(viewModel.word.chinese)", font: TNFont.ui(18), lang: nil) }
            }
            TNSectionTitle("Ví dụ")
            VStack(alignment: .leading, spacing: 12) {
                ForEach(Array(viewModel.word.examples.enumerated()), id: \.offset) { i, ex in
                    if i > 0 { Rectangle().fill(TNColor.track).frame(height: 1) }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(bold(ex.text, viewModel.word.english)).font(TNFont.ui(15))
                        Text(ex.translation).font(TNFont.ui(13)).foregroundStyle(TNColor.ink3)
                    }
                }
            }
            .tnCard()
            TNFlowLayout(spacing: 6) {
                ForEach(viewModel.word.collocations, id: \.self) { c in
                    Text(c).font(TNFont.ui(13)).padding(.horizontal, 10).padding(.vertical, 6)
                        .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 10)).overlay(RoundedRectangle(cornerRadius: 10).stroke(TNColor.lineStrong))
                }
            }
        } footer: {
            Button { router.push(.review) } label: { TNIconLabel("Luyện từ này 2 phút", icon: .bolt) }.buttonStyle(.tnPrimary)
        }
        .tnScreen()
        .task { await viewModel.load() }
    }

    private func equivalent(_ code: String, _ tone: TNTone, _ w: String, _ r: String, font: Font, lang: Language?) -> some View {
        TNRow(w, subtitle: r, leading: { TNIconBox(text: code, font: TNFont.ui(12, .bold), tone: tone) }, trailing: {
            if let lang { SpeakButton("Nghe \(w)") { Task { await viewModel.speak(w, language: lang) } } }
        })
        .font(font)
    }

    private func bold(_ text: String, _ term: String) -> AttributedString {
        var a = AttributedString(text)
        if let r = a.range(of: term) { a[r].inlinePresentationIntent = .stronglyEmphasized }
        return a
    }
}

#Preview {
    NavigationStack { WordDetailView(viewModel: UseCases.preview.makeWordDetailViewModel(id: "station")) }
        .environment(Router())
}
