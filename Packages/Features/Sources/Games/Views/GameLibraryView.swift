import SwiftUI
import PresentationKit

public struct GameLibraryView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: GameLibraryViewModel
    public init(viewModel: GameLibraryViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScroll {
            TNHeader("Thư viện trò chơi", size: 22, onBack: { router.pop() }) {
                Text("24 trò").font(TNFont.ui(13, .semibold)).foregroundStyle(TNColor.ink2)
            }
            TNFlowLayout(spacing: 6) { ForEach(viewModel.filters, id: \.self) { f in TNChip(f, selected: f == viewModel.filter, height: 34) { viewModel.filter = f } } }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(viewModel.filteredGames) { g in
                    Button { open(g) } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            TNIconBox(icon(g.kind), tone: tone(g.kind), size: 34)
                            Text(g.title).font(TNFont.ui(13, .bold)).lineLimit(2, reservesSpace: true)
                            Text(g.tag).font(TNFont.ui(11)).foregroundStyle(TNColor.ink3)
                        }
                        .foregroundStyle(TNColor.ink).frame(maxWidth: .infinity, minHeight: 104, alignment: .topLeading)
                        .padding(10).background(TNColor.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            Text("Kéo xuống để xem thêm 12 trò · có trò mới mỗi tuần").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3).frame(maxWidth: .infinity)
        }
        .tnScreen()
        .task { await viewModel.load() }
    }

    private func open(_ g: GameInfo) {
        switch g.kind {
        case .triple: router.push(.matchGame)
        case .connect: router.push(.connectGame)
        case .trap: router.push(.trapGame)
        case .rain: router.push(.wordRain)
        default: break
        }
    }
}

#Preview {
    NavigationStack { GameLibraryView(viewModel: UseCases.preview.makeGameLibraryViewModel()) }
        .environment(Router())
}
