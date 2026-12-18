import SwiftUI
import PresentationKit

public struct ReaderView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: ReaderViewModel
    public init(viewModel: ReaderViewModel) { _viewModel = State(initialValue: viewModel) }

    private let p1: [RubySegment] = [.init("築地", "つきじ"), .init("の"), .init("朝", "あさ"), .init("はとても"), .init("早", "はや"), .init("いです。"),
                                     .init("市場", "いちば", highlighted: true), .init("では"), .init("新鮮", "しんせん"), .init("な"), .init("魚", "さかな"), .init("が"), .init("売", "う"), .init("られています。")]
    private let p2: [RubySegment] = [.init("観光客", "かんこうきゃく"), .init("は"), .init("朝", "あさ"), .init("ごはんにお"), .init("寿司", "すし"), .init("を"), .init("食", "た"), .init("べます。")]

    public var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 14) {
                TNHeader("Đọc báo · N4", size: 15, onBack: { router.pop() }) {
                    TNCircleButton(.textSize, label: "Cỡ chữ") {}
                }
                HStack(spacing: 10) {
                    TNSegmented(ReaderViewModel.Mode.allCases, selection: $viewModel.mode) { $0.rawValue }
                    Toggle(isOn: $viewModel.furigana) { Text("ふりがな").font(TNFont.jp(13, .semibold)) }
                        .toggleStyle(.button).tint(TNColor.ja)
                        .accessibilityLabel("Furigana")
                }
            }
            .padding(.horizontal, 20).padding(.top, 12)

            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    if viewModel.mode != .vietnamese {
                        TNRubyText([.init("築地", "つきじ"), .init("の"), .init("朝", "あさ")], size: 28, showReading: viewModel.furigana)
                    }
                    Text("Buổi sáng ở chợ Tsukiji").font(TNFont.ui(14)).foregroundStyle(TNColor.ink3)
                    paragraph(p1, "Buổi sáng ở Tsukiji bắt đầu rất sớm. Ở chợ, người ta bán cá tươi.").padding(.top, 12)
                    paragraph(p2, "Du khách ăn sushi cho bữa sáng.").padding(.top, 10)
                }
                .padding(.horizontal, 24).padding(.vertical, 22)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .overlay(alignment: .top) {
                if let w = viewModel.selected { WordPopover(word: w) { viewModel.selected = nil } onSave: { Task { await viewModel.saveSelectedWord() } }
                    .padding(.horizontal, 20).padding(.top, 200) }
            }

            HStack(spacing: 12) {
                Button { Task { await viewModel.togglePlayback() } } label: {
                    Image(viewModel.playing ? TNIcon.pause : TNIcon.play).font(.system(size: 18, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 44, height: 44).background(TNColor.ja, in: Circle())
                }
                .buttonStyle(.plain).accessibilityLabel(viewModel.playing ? "Tạm dừng" : "Phát bài đọc")
                VStack(alignment: .leading, spacing: 6) {
                    Text("Nghe người bản xứ đọc").font(TNFont.ui(13, .semibold))
                    TNProgressBar(0.35, color: TNColor.ja, height: 4)
                }
                Button("0.8×") {}.buttonStyle(.tnSmallSoft)
            }
            .padding(.horizontal, 12).padding(.vertical, 10)
            .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(TNColor.line))
            .padding(.horizontal, 16).padding(.bottom, 8)
        }
        .tnScreen()
        .task { await viewModel.load() }
    }

    @ViewBuilder private func paragraph(_ segs: [RubySegment], _ vi: String) -> some View {
        if viewModel.mode != .vietnamese {
            TNRubyText(segs, size: 19, showReading: viewModel.furigana)
                .onTapGesture { viewModel.selected = "市場" }
        }
        if viewModel.mode != .original { Text(vi).font(TNFont.ui(14)).foregroundStyle(TNColor.ink3) }
    }
}

#Preview {
    NavigationStack { ReaderView(viewModel: UseCases.preview.makeReaderViewModel(id: "tsukiji")) }
        .environment(Router())
}
