import SwiftUI
import PresentationKit

public struct WritingView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: WritingViewModel
    public init(viewModel: WritingViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScroll(spacing: 16) {
            TNHeader("Luyện viết Hán tự", size: 16, onBack: { router.pop() }) {
                if !viewModel.characters.isEmpty {
                    Text("\(viewModel.index + 1)/\(viewModel.characters.count)").font(TNFont.ui(14, .semibold)).foregroundStyle(TNColor.ink2)
                }
            }
            switch viewModel.state {
            case .empty:
                TNEmptyState(.alert, tone: .warning, title: "Chưa có chữ Hán", message: "Kho từ chưa có từ tiếng Trung nào.") {
                    Button("Quay lại") { router.pop() }.buttonStyle(.tnOutline)
                }
            case .failed(let m):
                TNEmptyState(.alert, tone: .warning, title: "Không tải được", message: m) {
                    Button("Thử lại") { Task { await viewModel.load() } }.buttonStyle(.tnPrimary)
                }
            default:
                if let c = viewModel.currentChar { practice(c) } else { ProgressView().frame(maxWidth: .infinity, minHeight: 300) }
            }
        }
        .tnScreen()
        .task { await viewModel.load() }
    }

    @ViewBuilder private func practice(_ c: HanziInfo) -> some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 0) {
                if let py = c.pinyin { Text(py).font(TNFont.ui(30, .bold)).foregroundStyle(TNColor.zhInk) }
                Text(c.meaning ?? c.hanViet.map { "Hán Việt: \($0)" } ?? "Chữ trong \(c.words.count) từ đã có").font(TNFont.ui(18, .semibold))
            }
            Spacer()
            SpeakButton("Nghe đọc", tint: TNColor.zhInk) { Task { await viewModel.play() } }
            if let hv = c.hanViet { smallTag(hv.uppercased()) }
        }
        // Ô luyện viết 米字格 + chữ mờ để tô + nét người học vẽ
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous).fill(TNColor.surface)
            GuideGrid().stroke(TNColor.zhTint, style: StrokeStyle(lineWidth: 1.5, dash: [6, 6]))
            Text(c.character).font(TNFont.zh(220)).foregroundStyle(viewModel.showModel ? TNColor.ink.opacity(0.85) : TNColor.track)
            Canvas { ctx, _ in
                for s in viewModel.allStrokes where s.count > 1 {
                    var p = Path(); p.addLines(s)
                    ctx.stroke(p, with: .color(TNColor.zh), style: StrokeStyle(lineWidth: 10, lineCap: .round, lineJoin: .round))
                }
            }
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { viewModel.addPoint($0.location) }
                .onEnded { _ in viewModel.endStroke() })
            Text("\(viewModel.strokes.count)").font(TNFont.ui(13, .bold)).foregroundStyle(.white).frame(width: 28, height: 28)
                .background(TNColor.zh, in: Circle()).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing).padding(12)
                .accessibilityLabel("Đã vẽ \(viewModel.strokes.count) nét")
        }
        .frame(width: 280, height: 280)
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(TNColor.zh, lineWidth: 2))
        .frame(maxWidth: .infinity)
        .accessibilityLabel("Ô viết chữ \(c.character)")

        HStack(spacing: 10) {
            toolButton(viewModel.showModel ? "Ẩn mẫu" : "Xem mẫu", .play) { viewModel.showModel.toggle() }
            toolButton("Xoá nét", .back) { viewModel.undo() }
            toolButton("Viết lại", .refresh) { viewModel.clear() }
        }
        HStack(spacing: 10) {
            Button("Chữ trước") { viewModel.previous() }.buttonStyle(.tnOutline).disabled(viewModel.index == 0)
            Button("Chữ tiếp theo") { viewModel.next() }.buttonStyle(.tnPrimary).disabled(viewModel.index + 1 >= viewModel.characters.count)
        }
        if !c.words.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("TỪ CÓ CHỮ \(c.character)").font(TNFont.ui(12, .semibold)).tracking(0.5).foregroundStyle(TNColor.ink2)
                ForEach(c.words.prefix(5)) { w in compound(w.chinese, w.pinyin ?? "", w.vietnamese) }
            }
            .tnCard(vertical: 14, horizontal: 16, radius: 16)
        }
    }

    private func smallTag(_ t: String) -> some View {
        Text(t).font(TNFont.ui(13, .medium)).padding(.horizontal, 10).frame(height: 32)
            .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 8)).overlay(RoundedRectangle(cornerRadius: 8).stroke(TNColor.line))
    }
    private func toolButton(_ t: String, _ i: TNIcon, _ a: @escaping () -> Void) -> some View {
        Button(action: a) { TNIconLabel(t, icon: i).font(TNFont.ui(14, .medium)) }.buttonStyle(TNOutlineButtonStyle(height: 48))
    }
    private func compound(_ zh: String, _ py: String, _ vi: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(zh).font(TNFont.zh(18)); Text(py).font(TNFont.ui(14, .semibold)).foregroundStyle(TNColor.zhInk)
            Spacer(); Text(vi).font(TNFont.ui(14)).foregroundStyle(TNColor.ink2)
        }
    }
}

#Preview {
    NavigationStack { WritingView(viewModel: UseCases.preview.makeWritingViewModel()) }
        .environment(Router())
}
