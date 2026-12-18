import SwiftUI
import PresentationKit

public struct HandwritingView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: HandwritingViewModel
    public init(viewModel: HandwritingViewModel) { _viewModel = State(initialValue: viewModel) }


    public var body: some View {
        TNScreenWithFooter {
            TNHeader("Viết để tra từ", size: 19, onBack: { router.pop() }) {
                Text("Tự nhận Nhật/Trung").font(TNFont.ui(12, .semibold)).foregroundStyle(TNColor.ink2)
            }
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 22, style: .continuous).fill(TNColor.surface)
                Canvas { ctx, size in
                    var g = Path()
                    g.move(to: CGPoint(x: size.width / 2, y: 0)); g.addLine(to: CGPoint(x: size.width / 2, y: size.height))
                    g.move(to: CGPoint(x: 0, y: size.height / 2)); g.addLine(to: CGPoint(x: size.width, y: size.height / 2))
                    ctx.stroke(g, with: .color(TNColor.line), style: StrokeStyle(lineWidth: 1.5, dash: [6, 6]))
                    for s in viewModel.allStrokes where s.count > 1 {
                        var p = Path(); p.addLines(s)
                        ctx.stroke(p, with: .color(TNColor.ink), style: StrokeStyle(lineWidth: 11, lineCap: .round, lineJoin: .round))
                    }
                }
                .gesture(DragGesture(minimumDistance: 0).onChanged { viewModel.addPoint($0.location) }.onEnded { _ in viewModel.endStroke() })
                HStack(spacing: 6) {
                    TNCircleButton(.undo, label: "Hoàn tác", bordered: false, size: 40) { viewModel.undo() }.background(TNColor.background, in: RoundedRectangle(cornerRadius: 12))
                    TNCircleButton(.trash, label: "Xoá", bordered: false, size: 40) { viewModel.clear() }.background(TNColor.background, in: RoundedRectangle(cornerRadius: 12))
                }
                .padding(10)
            }
            .frame(height: 300)
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(TNColor.line))
            .accessibilityLabel("Ô viết tay")
            HStack {
                ForEach(viewModel.candidates, id: \.self) { c in
                    Button { viewModel.candidate = c } label: {
                        Text(c).font(TNFont.zh(28)).foregroundStyle(TNColor.ink).frame(width: 58, height: 58)
                            .background(viewModel.candidate == c ? TNColor.enTint : TNColor.surface, in: RoundedRectangle(cornerRadius: 14))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(viewModel.candidate == c ? TNColor.en : TNColor.lineStrong, lineWidth: viewModel.candidate == c ? 2 : 1))
                    }
                    .buttonStyle(.plain)
                    if c != viewModel.candidates.last { Spacer() }
                }
            }
            HStack(spacing: 16) {
                Text(viewModel.candidate).font(TNFont.zh(60))
                VStack(alignment: .leading, spacing: 6) {
                    meaning("HÁN VIỆT", "MỘC · cây, gỗ", TNColor.warningInk)
                    meaning("TRUNG", "mù", TNColor.zhInk)
                    meaning("NHẬT", "き · モク", TNColor.jaInk)
                    meaning("ANH", "tree, wood", TNColor.enInk)
                }
            }
            .tnCard()
        } footer: {
            Button {} label: { TNIconLabel("Lưu vào sổ từ vựng", icon: .plus) }.buttonStyle(.tnPrimary)
        }
        .tnScreen()
    }

    private func meaning(_ l: String, _ v: String, _ c: Color) -> some View {
        HStack(spacing: 10) { Text(l).font(TNFont.ui(12, .bold)).foregroundStyle(c).frame(width: 64, alignment: .leading); Text(v).font(TNFont.ui(14, .semibold)) }
    }
}

#Preview {
    NavigationStack { HandwritingView(viewModel: UseCases.preview.makeHandwritingViewModel()) }
        .environment(Router())
}
