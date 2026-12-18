import SwiftUI
import PresentationKit

public struct WritingView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: WritingViewModel
    public init(viewModel: WritingViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScroll(spacing: 16) {
            TNHeader("Luyện viết · HSK 1", size: 16, onBack: { router.pop() }) {
                Text("3/10").font(TNFont.ui(14, .semibold)).foregroundStyle(TNColor.ink2)
            }
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("xué").font(TNFont.ui(30, .bold)).foregroundStyle(TNColor.zhInk)
                    Text("học").font(TNFont.ui(18, .semibold))
                }
                Spacer()
                HStack(spacing: 8) { smallTag("\(viewModel.totalStrokes) nét"); smallTag("Bộ 子") }
            }
            // Ô luyện viết 米字格 + chữ mờ + nét đã viết
            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous).fill(TNColor.surface)
                GuideGrid().stroke(TNColor.zhTint, style: StrokeStyle(lineWidth: 1.5, dash: [6, 6]))
                Text("学").font(TNFont.zh(220)).foregroundStyle(TNColor.track)
                Text("学").font(TNFont.zh(220)).foregroundStyle(TNColor.ink)
                    .mask(alignment: .top) { Rectangle().frame(height: 280 * 0.36) }
                Canvas { ctx, _ in
                    for s in viewModel.allStrokes where s.count > 1 {
                        var p = Path(); p.addLines(s)
                        ctx.stroke(p, with: .color(TNColor.zh), style: StrokeStyle(lineWidth: 10, lineCap: .round, lineJoin: .round))
                    }
                }
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { viewModel.addPoint($0.location) }
                    .onEnded { _ in viewModel.endStroke() })
                Text("4").font(TNFont.ui(13, .bold)).foregroundStyle(.white).frame(width: 28, height: 28)
                    .background(TNColor.zh, in: Circle()).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing).padding(12)
            }
            .frame(width: 280, height: 280)
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(TNColor.zh, lineWidth: 2))
            .frame(maxWidth: .infinity)
            .accessibilityLabel("Ô viết chữ 学, đã viết 3 trên 8 nét")

            VStack(alignment: .leading, spacing: 8) {
                Text("Thứ tự nét · \(viewModel.doneStrokes)/\(viewModel.totalStrokes)").font(TNFont.ui(13, .semibold)).foregroundStyle(TNColor.ink2)
                HStack(spacing: 6) {
                    ForEach(0..<viewModel.totalStrokes, id: \.self) { i in
                        ZStack {
                            RoundedRectangle(cornerRadius: 8, style: .continuous).fill(i < viewModel.doneStrokes ? TNColor.zhTint : (i == viewModel.doneStrokes ? TNColor.surface : TNColor.track))
                            if i <= viewModel.doneStrokes {
                                Text("学").font(TNFont.zh(26)).foregroundStyle(i == viewModel.doneStrokes ? TNColor.ink : TNColor.zhInk)
                                    .mask(alignment: .top) { Rectangle().frame(height: i == viewModel.doneStrokes ? 36 : CGFloat(6 + i * 4)) }
                            }
                        }
                        .frame(width: 36, height: 36)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(i == viewModel.doneStrokes ? TNColor.zh : .clear, lineWidth: 2))
                    }
                }
                .accessibilityHidden(true)
            }
            HStack(spacing: 10) {
                toolButton("Xem mẫu", .play) {}
                toolButton("Gợi ý", .bulb) {}
                toolButton("Viết lại", .refresh) { viewModel.clear() }
            }
            VStack(alignment: .leading, spacing: 8) {
                Text("TỪ GHÉP").font(TNFont.ui(12, .semibold)).tracking(0.5).foregroundStyle(TNColor.ink2)
                compound("学生", "xuésheng", "học sinh")
                compound("学习", "xuéxí", "học tập")
            }
            .tnCard(vertical: 14, horizontal: 16, radius: 16)
        }
        .tnScreen()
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
