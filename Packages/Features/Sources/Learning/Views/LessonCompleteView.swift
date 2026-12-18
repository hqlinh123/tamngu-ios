import SwiftUI
import PresentationKit

public struct LessonCompleteView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: LessonCompleteViewModel
    public init(viewModel: LessonCompleteViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        ZStack {
            Confetti().accessibilityHidden(true)
            VStack(spacing: 16) {
                Image(.trophy).font(.system(size: 70)).foregroundStyle(TNColor.warning)
                    .frame(width: 150, height: 150).background(TNColor.warningTint, in: Circle())
                VStack(spacing: 6) {
                    Text(viewModel.praise).font(TNFont.ui(30, .bold))
                    Text(viewModel.title).font(TNFont.ui(15)).foregroundStyle(TNColor.ink3)
                }
                HStack(spacing: 10) {
                    stat("+\(viewModel.result.xp)", "XP", TNColor.enInk)
                    stat("\(viewModel.accuracyPercent)%", "chính xác", TNColor.successInk)
                    stat("\(viewModel.result.newWords)", "từ mới", TNColor.jaInk)
                }
                HStack(spacing: 12) {
                    Image(.flame).font(.system(size: 26)).foregroundStyle(TNColor.streakInk)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Chuỗi \(viewModel.result.streak) ngày!").font(TNFont.ui(16, .bold)).foregroundStyle(TNColor.streakInk)
                        Text("Quay lại ngày mai để giữ chuỗi nhé").font(TNFont.ui(13)).foregroundStyle(TNColor.tipInk)
                    }
                    Spacer()
                }
                .tnCard(TNColor.streakTint, vertical: 14, horizontal: 16, radius: 18)
                Spacer()
                HStack(spacing: 10) {
                    Button { router.push(.shareCard) } label: { TNIconLabel("Chia sẻ", icon: .share) }.buttonStyle(TNOutlineButtonStyle(height: 54))
                    Button("Tiếp tục") { router.popToRoot() }.buttonStyle(.tnPrimary)
                }
            }
            .padding(.horizontal, 20).padding(.top, 40).padding(.bottom, 8)
        }
        .tnScreen()
        .sensoryFeedback(.success, trigger: viewModel.result.xp)
    }

    private func stat(_ v: String, _ l: String, _ c: Color) -> some View {
        VStack(spacing: 2) { Text(v).font(TNFont.ui(24, .bold)).foregroundStyle(c); Text(l).font(TNFont.ui(12)).foregroundStyle(TNColor.ink3) }
            .frame(maxWidth: .infinity).padding(.vertical, 14)
            .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

#Preview {
    NavigationStack { LessonCompleteView(viewModel: LessonCompleteViewModel(result: LessonResult(xp: 25, accuracy: 0.92, newWords: 4, streak: 3), title: "Chào hỏi · Bài 1")) }
        .environment(Router())
}
