import SwiftUI
import PresentationKit

public struct TrapGameView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: TrapGameViewModel
    public init(viewModel: TrapGameViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScreenWithFooter(spacing: 16) {
            ExerciseProgressHeader(value: 3 / 8, label: "3/8", color: TNColor.warning) { router.pop() }
            VStack(alignment: .leading, spacing: 12) {
                TNTag("CẶP BẪY NHẬT – TRUNG", tone: .warning, icon: .alert)
                Text("Chữ gần giống nhau, nghĩa khác hẳn!").font(TNFont.ui(22, .bold))
            }
            HStack(spacing: 12) {
                trapCard("TIẾNG NHẬT", "手紙", "てがみ · tegami", "lá thư", .ja, dashed: false)
                trapCard("TIẾNG TRUNG", "手纸", "shǒuzhǐ", "= ?", .zh, dashed: true)
            }
            VStack(spacing: 10) {
                ForEach(viewModel.options, id: \.self) { o in
                    let correct = o == "Giấy vệ sinh"
                    let show = viewModel.picked != nil
                    Button { viewModel.picked = o } label: {
                        HStack(spacing: 8) {
                            if show && correct { Image(.check) }
                            Text(o).font(TNFont.ui(16, show && correct ? .bold : .regular))
                            Spacer()
                        }
                        .foregroundStyle(show && correct ? TNColor.successInk : TNColor.ink3)
                        .padding(.horizontal, 16).frame(minHeight: 54)
                        .background(show && correct ? TNColor.successTint : TNColor.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(show && correct ? TNColor.success : TNColor.lineStrong, lineWidth: show && correct ? 2 : 1))
                    }
                    .buttonStyle(.plain)
                }
            }
            TNTipCard(markdown: "**Mẹo nhớ:** muốn gửi thư cho bạn người Trung, hãy viết **信** (xìn) chứ đừng viết **手纸** nhé!")
        } footer: {
            Button("Tiếp tục · +15 XP") { router.pop() }.buttonStyle(.tnAccent(TNColor.success))
        }
        .tnScreen()
    }

    private func trapCard(_ label: String, _ w: String, _ r: String, _ m: String, _ tone: TNTone, dashed: Bool) -> some View {
        VStack(spacing: 4) {
            Text(label).font(TNFont.ui(12, .bold)).foregroundStyle(tone.ink)
            Text(w).font(tone == .ja ? TNFont.jp(40) : TNFont.zh(40))
            Text(r).font(TNFont.ui(13)).foregroundStyle(TNColor.ink3)
            Text(m).font(TNFont.ui(14, .bold)).foregroundStyle(tone.ink).padding(.horizontal, 10).padding(.vertical, 4)
                .background(tone.tint, in: RoundedRectangle(cornerRadius: 8)).padding(.top, 6)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 16)
        .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(dashed ? TNColor.zh : .clear, style: StrokeStyle(lineWidth: 2, dash: [6, 4])))
    }
}

#Preview {
    NavigationStack { TrapGameView(viewModel: UseCases.preview.makeTrapGameViewModel()) }
        .environment(Router())
}
