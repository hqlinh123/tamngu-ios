import SwiftUI
import PresentationKit

public struct ToneCoachView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: ToneCoachViewModel
    public init(viewModel: ToneCoachViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScroll {
            TNHeader("Thanh điệu tiếng Trung", size: 19, onBack: { router.pop() })
            switch viewModel.state {
            case .empty:
                TNEmptyState(.alert, tone: .warning, title: "Chưa có từ", message: "Kho từ chưa có từ tiếng Trung kèm pinyin.") { EmptyView() }
            case .failed(let m):
                TNEmptyState(.alert, tone: .warning, title: "Không tải được", message: m) {
                    Button("Thử lại") { Task { await viewModel.load() } }.buttonStyle(.tnPrimary)
                }
            default:
                if let w = viewModel.word { card(w) } else { ProgressView().frame(maxWidth: .infinity, minHeight: 200) }
            }
        }
        .tnScreen()
        .task { await viewModel.load() }
    }

    private func card(_ w: Word) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                (Text(w.chinese).font(TNFont.zh(28)) + Text("  \(w.pinyin ?? "") · \(w.vietnamese)").font(TNFont.ui(18, .bold)))
                Spacer(); TNTag("Tiếng Trung", tone: .zh)
            }
            PitchChart(model: ToneMarks.contour(viewModel.tones), user: [])
                .frame(height: 124)
                .accessibilityLabel("Đường cao độ mẫu: " + viewModel.tones.map(ToneMarks.name).joined(separator: ", "))
            Text(viewModel.tones.map(ToneMarks.name).joined(separator: " · ")).font(TNFont.ui(13)).foregroundStyle(TNColor.ink2)
            if viewModel.listening || !viewModel.heard.isEmpty {
                Text(viewModel.listening ? "Đang nghe… \(viewModel.heard)" : "Máy nghe được: \(viewModel.heard)").font(TNFont.ui(14)).foregroundStyle(TNColor.ink2)
            }
            switch viewModel.result {
            case .correct?: TNTipCard(markdown: "**Chuẩn!** Máy nghe đúng **\(w.chinese)** — thanh điệu của bạn rõ ràng.")
            case .wrong(let heard)?: TNTipCard(markdown: "Máy nghe thành **\(heard)** thay vì **\(w.chinese)**. Nghe chậm rồi nhấn rõ \(viewModel.tones.map(ToneMarks.name).joined(separator: ", ")) nhé.")
            case .silent?: TNTipCard(markdown: "Chưa nghe rõ. Nói to, gần micro hơn một chút.")
            case nil: EmptyView()
            }
            if viewModel.permissionDenied {
                Text("Cần cho phép micro và nhận dạng giọng nói trong Cài đặt để luyện đọc.").font(TNFont.ui(13)).foregroundStyle(TNColor.jaInk)
            }
            if let e = viewModel.micError { Text(e).font(TNFont.ui(13)).foregroundStyle(TNColor.jaInk) }
            HStack(spacing: 10) {
                Button { Task { await viewModel.playModel(slow: true) } } label: { TNIconLabel("Nghe mẫu", icon: .speaker) }
                    .buttonStyle(TNPrimaryButtonStyle(background: TNColor.background, foreground: TNColor.ink, height: 46))
                Button { Task { await viewModel.toggleListening() } } label: { TNIconLabel(viewModel.listening ? "Xong" : "Đọc lại", icon: .mic) }
                    .buttonStyle(.tnAccent(TNColor.zh, height: 46))
            }
            .font(TNFont.ui(14, .semibold))
            Button("Từ tiếp theo") { viewModel.next() }.buttonStyle(.tnOutline)
        }
        .tnCard()
    }

    private func legend(_ c: Color, _ t: String) -> some View {
        HStack(spacing: 6) { Capsule().fill(c).frame(width: 16, height: 4); Text(t).font(TNFont.ui(12)).foregroundStyle(TNColor.ink2) }
    }
}

#Preview {
    NavigationStack { ToneCoachView(viewModel: UseCases.preview.makeToneCoachViewModel()) }
        .environment(Router())
}
