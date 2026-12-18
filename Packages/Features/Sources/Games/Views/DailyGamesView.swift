import SwiftUI
import PresentationKit

public struct DailyGamesView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: DailyGamesViewModel
    public init(viewModel: DailyGamesViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScreenWithFooter {
            TNHeader("Trò chơi hôm nay", size: 20, onBack: { router.pop() }) {
                HStack(spacing: 4) { Text("∞").font(TNFont.ui(18)); Text("Vô hạn") }
                    .font(TNFont.ui(13, .bold)).foregroundStyle(TNColor.successInk).padding(.horizontal, 10).frame(height: 30).background(TNColor.successTint, in: Capsule())
            }
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Image(.sparkle).font(.system(size: 20)).foregroundStyle(Color(hex: 0x1E44C4)).frame(width: 40, height: 40).background(.white, in: RoundedRectangle(cornerRadius: 12))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("5 ván mới, tạo riêng cho bạn").font(TNFont.ui(16, .bold))
                        Text("Từ 85 từ bạn đang học · lúc 06:00").font(TNFont.ui(13))
                    }
                }
                HStack(spacing: 10) {
                    TNProgressBar(0.4, color: .white, track: .white.opacity(0.3), height: 8)
                    Text("2 / 5 ván").font(TNFont.ui(13, .semibold))
                    Text("Bộ mới sau \(viewModel.countdown)").font(TNFont.ui(13, .semibold)).padding(.horizontal, 8).padding(.vertical, 3).background(.white.opacity(0.2), in: RoundedRectangle(cornerRadius: 8))
                }
            }
            .foregroundStyle(.white).tnCard(TNColor.en, padding: 16, radius: 22)
            VStack(spacing: 8) {
                ForEach(viewModel.games) { g in
                    HStack(spacing: 12) {
                        TNIconBox(icon(g.kind), tone: tone(g.kind), size: 40, radius: 12)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(g.title).font(TNFont.ui(14, .semibold))
                            Text(g.source).font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
                        }
                        Spacer()
                        if let s = g.score {
                            HStack(spacing: 4) { Image(.check); Text(s) }.font(TNFont.ui(13, .bold)).foregroundStyle(TNColor.successInk)
                        } else {
                            Button("Chơi") { router.push(g.kind == .rain ? .wordRain : .connectGame) }.buttonStyle(.tnSmall)
                        }
                    }
                    .tnCard(vertical: 10, horizontal: 12, radius: 16)
                }
            }
        } footer: {
            Button {
                Task { await viewModel.loadMore() }
            } label: { HStack(spacing: 8) { Text("∞").font(TNFont.ui(20)); Text("Tạo thêm ván mới") } }
                .buttonStyle(.tnPrimary)
            Text("Mỗi ván là một bộ câu hỏi khác, chơi bao nhiêu cũng được.").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
        }
        .tnScreen()
        .task { await viewModel.load() }
    }
}

#Preview {
    NavigationStack { DailyGamesView(viewModel: UseCases.preview.makeDailyGamesViewModel()) }
        .environment(Router())
}
