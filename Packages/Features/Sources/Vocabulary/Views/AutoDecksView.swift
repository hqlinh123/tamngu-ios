import SwiftUI
import PresentationKit

public struct AutoDecksView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: AutoDecksViewModel
    public init(viewModel: AutoDecksViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScreenWithFooter {
            TNHeader("Bộ từ tự làm mới", size: 20, onBack: { router.pop() }) {
                HStack(spacing: 4) { Text("∞").font(TNFont.ui(18)); Text("Vô hạn") }
                    .font(TNFont.ui(13, .bold)).foregroundStyle(TNColor.successInk).padding(.horizontal, 10).frame(height: 30)
                    .background(TNColor.successTint, in: Capsule())
            }
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    TNIconBox(.refresh, tone: .zh, size: 40, radius: 12)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Đã làm mới lúc 06:00").font(TNFont.ui(15, .bold))
                        Text("4 bộ mới · 85 từ chọn riêng cho bạn").font(TNFont.ui(13)).foregroundStyle(TNColor.ink3)
                    }
                }
                TNSegmented(AutoDecksViewModel.Cadence.allCases, selection: $viewModel.cadence) { $0.rawValue }
            }
            .tnCard()
            HStack(spacing: 8) {
                TNTextField(nil, placeholder: "Chủ đề bất kỳ: phỏng vấn IT, anime…", text: $viewModel.topic, height: 48)
                Button { Task { await viewModel.generate() } } label: {
                    Group { if viewModel.generating { ProgressView().tint(TNColor.onInverse) } else { Image(.sparkle) } }
                        .font(.system(size: 20)).foregroundStyle(TNColor.onInverse)
                        .frame(width: 48, height: 48).background(TNColor.inverse, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain).accessibilityLabel("Tạo bộ từ bằng AI")
            }
            TNSectionTitle("Mới hôm nay")
            VStack(spacing: 10) {
                ForEach(Array(viewModel.decks.enumerated()), id: \.element.id) { i, d in
                    HStack(spacing: 12) {
                        deckIcon(d)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(d.title).font(TNFont.ui(15, .semibold))
                            Text(d.subtitle).font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
                        }
                        Spacer()
                        Button("Học") { router.push(.review) }.buttonStyle(TNSmallButtonStyle(filled: i == 0))
                    }
                    .tnCard(padding: 12, radius: 18)
                }
            }
        } footer: {
            Button { Task { await viewModel.refresh() } } label: { TNIconLabel("Làm mới thêm bộ từ ngay", icon: .refresh) }
                .buttonStyle(TNOutlineButtonStyle(height: 50))
        }
        .tnScreen()
        .task { await viewModel.refresh() }
    }

    @ViewBuilder private func deckIcon(_ d: Deck) -> some View {
        switch d.source {
        case .mistakes: TNIconBox(.target, tone: .ja, size: 48, radius: 14)
        case .article: TNIconBox(text: "市", font: TNFont.jp(22), tone: .ja, size: 48, radius: 14)
        case .goal: TNIconBox(.briefcase, tone: .en, size: 48, radius: 14)
        case .ai: TNIconBox(.sparkle, tone: .success, size: 48, radius: 14)
        case .topic: TNIconBox(.plane, tone: .zh, size: 48, radius: 14)
        }
    }
}

#Preview {
    NavigationStack { AutoDecksView(viewModel: UseCases.preview.makeAutoDecksViewModel()) }
        .environment(Router())
}
