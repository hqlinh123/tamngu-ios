import SwiftUI
import PresentationKit

public struct BadgesView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: BadgesViewModel
    public init(viewModel: BadgesViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScroll {
            TNHeader("Thành tích & linh vật", size: 19, onBack: { router.pop() })
            HStack(spacing: 16) {
                Mascot().frame(width: 96, height: 96)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Ngữ · cấp 7").font(TNFont.ui(18, .bold))
                    Text("Lên cấp 8: còn 160 XP").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
                    TNProgressBar(0.72, color: TNColor.en, height: 8)
                    Text("Cấp 10 mở trang phục kimono").font(TNFont.ui(12, .semibold)).foregroundStyle(TNColor.warningInk)
                }
            }
            .tnCard()
            TNSectionTitle("Huy hiệu") { Text("23 / 60").font(TNFont.ui(13)).foregroundStyle(TNColor.ink3) }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(viewModel.badges) { b in
                    VStack(spacing: 6) {
                        Image(systemName: b.unlocked ? b.icon : "lock").font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(b.unlocked ? TNColor.warningInk : TNColor.disabled)
                            .frame(width: 52, height: 52).background(b.unlocked ? TNColor.warningTint : TNColor.track, in: Circle())
                        Text(b.title).font(TNFont.ui(12, .bold)).multilineTextAlignment(.center)
                        Text(b.detail).font(TNFont.ui(11)).foregroundStyle(TNColor.ink3)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 12).padding(.horizontal, 8)
                    .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .tnScreen()
        .task { await viewModel.load() }
    }
}

#Preview {
    NavigationStack { BadgesView(viewModel: UseCases.preview.makeBadgesViewModel()) }
        .environment(Router())
}
