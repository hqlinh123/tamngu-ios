import SwiftUI
import PresentationKit

public struct FriendsView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: FriendsViewModel
    public init(viewModel: FriendsViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScroll {
            TNHeader("Bạn bè & xếp hạng", size: 19, onBack: { router.pop() }) {
                TNCircleButton(.addFriend, label: "Thêm bạn") { router.push(.referral) }
            }
            TNSegmented(FriendsViewModel.Tab.allCases, selection: $viewModel.tab, height: 38) { $0.rawValue }
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    TNIconBox(.trophy, tone: .warning)
                    Text("Giải Bạc").font(TNFont.ui(16, .bold)); Spacer()
                    Text("còn 2 ngày").font(TNFont.ui(13)).foregroundStyle(TNColor.ink3)
                }
                .padding(.bottom, 8)
                ForEach(viewModel.board) { e in
                    if e.rank == 6 {
                        HStack(spacing: 8) {
                            Rectangle().stroke(TNColor.success, style: StrokeStyle(lineWidth: 2, dash: [6, 4])).frame(height: 1)
                            Text("TOP 5 LÊN GIẢI VÀNG").font(TNFont.ui(11, .bold)).foregroundStyle(TNColor.successInk).fixedSize()
                            Rectangle().stroke(TNColor.success, style: StrokeStyle(lineWidth: 2, dash: [6, 4])).frame(height: 1)
                        }
                        .padding(.vertical, 4)
                    }
                    HStack(spacing: 10) {
                        Text("\(e.rank)").font(TNFont.ui(14, .bold)).foregroundStyle(e.rank < 4 ? TNColor.warningInk : TNColor.ink2).frame(width: 20)
                        InitialAvatar(String(e.name.prefix(1)), tone: [TNTone.ja, .en, .zh, .warning, .neutral][e.rank % 5], inverse: e.isMe)
                        Text(e.name).font(TNFont.ui(15, e.isMe ? .bold : .medium)); Spacer()
                        Text("\(e.xp.formatted()) XP").font(TNFont.ui(14, .bold))
                    }
                    .padding(.horizontal, 10).padding(.vertical, 8)
                    .background(e.isMe ? TNColor.enTint : .clear, in: RoundedRectangle(cornerRadius: 12))
                }
            }
            .tnCard(padding: 12)
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    InitialAvatar("M", tone: .en)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Thử thách chuỗi với Minh").font(TNFont.ui(15, .bold))
                        Text("5/7 ngày · cả hai phải học mỗi ngày").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
                    }
                    Spacer()
                    Button("Cổ vũ") {}.font(TNFont.ui(13, .bold)).foregroundStyle(TNColor.warningInk).padding(.horizontal, 12).frame(height: 36)
                        .background(TNColor.warningTint, in: RoundedRectangle(cornerRadius: 10))
                }
                HStack(spacing: 4) { ForEach(0..<7, id: \.self) { i in Capsule().fill(i < 5 ? TNColor.warning : TNColor.track).frame(height: 8) } }
            }
            .tnCard()
        }
        .tnScreen()
        .task { await viewModel.load() }
    }
}

#Preview {
    NavigationStack { FriendsView(viewModel: UseCases.preview.makeFriendsViewModel()) }
        .environment(Router())
}
