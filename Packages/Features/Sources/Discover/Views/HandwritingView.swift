import SwiftUI
import PresentationKit

public struct HandwritingView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: HandwritingViewModel
    public init(viewModel: HandwritingViewModel) { _viewModel = State(initialValue: viewModel) }


    public var body: some View {
        TNScreenWithFooter {
            TNHeader("Viết để tra từ", size: 19, onBack: { router.pop() }) {
                Text(viewModel.recognizing ? "Đang nhận dạng…" : "Tự nhận Nhật/Trung").font(TNFont.ui(12, .semibold)).foregroundStyle(TNColor.ink2)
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
            .background(GeometryReader { g in Color.clear.onAppear { viewModel.canvas = g.size } })
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(TNColor.line))
            .accessibilityLabel("Ô viết tay")
            if viewModel.candidates.isEmpty {
                Text(viewModel.strokes.isEmpty ? "Viết một chữ Hán hoặc kana vào ô trên." : "Chưa nhận ra chữ — viết to, rõ từng nét hơn nhé.")
                    .font(TNFont.ui(14)).foregroundStyle(TNColor.ink3)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(viewModel.candidates, id: \.self) { c in
                            Button { Task { await viewModel.choose(c) } } label: {
                                Text(c).font(TNFont.zh(28)).foregroundStyle(TNColor.ink).frame(minWidth: 58, minHeight: 58).padding(.horizontal, c.count > 1 ? 8 : 0)
                                    .background(viewModel.candidate == c ? TNColor.enTint : TNColor.surface, in: RoundedRectangle(cornerRadius: 14))
                                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(viewModel.candidate == c ? TNColor.en : TNColor.lineStrong, lineWidth: viewModel.candidate == c ? 2 : 1))
                            }
                            .buttonStyle(.plain).accessibilityLabel("Chữ \(c)")
                        }
                    }
                }
            }
            if let c = viewModel.candidate {
                if viewModel.results.isEmpty {
                    Text("Chưa có từ nào chứa “\(c)” trong từ điển của Tam Ngữ.").font(TNFont.ui(14)).foregroundStyle(TNColor.ink3)
                }
                ForEach(viewModel.results) { w in
                    HStack(alignment: .top, spacing: 16) {
                        Text(w.chinese).font(TNFont.zh(40)).frame(minWidth: 64)
                        VStack(alignment: .leading, spacing: 6) {
                            if let hv = w.hanViet { meaning("HÁN VIỆT", "\(hv.uppercased()) · \(w.vietnamese)", TNColor.warningInk) } else { meaning("NGHĨA", w.vietnamese, TNColor.warningInk) }
                            meaning("TRUNG", w.pinyin ?? w.chinese, TNColor.zhInk)
                            meaning("NHẬT", w.japanese + (w.kana.map { $0 == w.japanese ? "" : " · \($0)" } ?? ""), TNColor.jaInk)
                            meaning("ANH", w.english, TNColor.enInk)
                            Button { Task { await viewModel.saveWord(w) } } label: {
                                TNIconLabel(viewModel.savedIDs.contains(w.id) ? "Đã lưu" : "Lưu vào sổ từ", icon: viewModel.savedIDs.contains(w.id) ? .check : .plus)
                            }
                            .buttonStyle(.tnSmallSoft).disabled(viewModel.savedIDs.contains(w.id))
                        }
                    }
                    .tnCard()
                }
            }
        } footer: {
            Button("Viết chữ khác") { viewModel.clear() }.buttonStyle(.tnOutline).disabled(viewModel.strokes.isEmpty)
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
