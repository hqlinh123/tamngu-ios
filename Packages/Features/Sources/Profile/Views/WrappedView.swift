import SwiftUI
import PresentationKit

public struct WrappedView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: WrappedViewModel
    public init(viewModel: WrappedViewModel) { _viewModel = State(initialValue: viewModel) }
    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 4) { ForEach(0..<5, id: \.self) { i in Capsule().fill(.white.opacity(i < 2 ? 1 : 0.35)).frame(height: 4) } }
            HStack {
                Spacer()
                Button { router.pop() } label: { Image(.close).font(.system(size: 20, weight: .semibold)).frame(width: 44, height: 44) }
                    .accessibilityLabel("Đóng")
            }
            if let s = viewModel.summary {
                VStack(alignment: .leading, spacing: 6) {
                    Text(String(s.year)).font(TNFont.ui(96, .bold)).tracking(-3)
                    Text("năm học ngoại ngữ của \(s.name)").font(TNFont.ui(22, .semibold))
                }
                card("\(s.wordsLearned) từ", "đã học, trên cả 3 ngôn ngữ")
                HStack(spacing: 12) { card(viewModel.hours, "thời gian học"); card("\(s.activeDays) ngày", "có học · chuỗi dài nhất \(s.longestStreak)") }
                if let w = s.topWord {
                    card(w.japanese, "từ bạn ôn nhiều nhất · \(w.vietnamese)", font: TNFont.jp(30))
                } else {
                    card("\(s.lessons) bài", "đã hoàn thành")
                }
            } else {
                ProgressView().tint(.white).frame(maxWidth: .infinity, minHeight: 200)
            }
            Spacer()
            ShareLink(item: viewModel.shareText) {
                TNIconLabel("Chia sẻ lên Story", icon: .share)
            }
            .buttonStyle(TNPrimaryButtonStyle(background: .white, foreground: Color(hex: 0x101626)))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20).padding(.bottom, 8)
        .background(TNColor.en.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .task { await viewModel.load() }
    }
    private func card(_ big: String, _ label: String, font: Font = TNFont.ui(30, .bold)) -> some View {
        VStack(alignment: .leading, spacing: 4) { Text(big).font(font); Text(label).font(TNFont.ui(14)).foregroundStyle(Color(hex: 0x3D4250)) }
            .foregroundStyle(Color(hex: 0x101626)).tnCard(.white, padding: 16)
    }
}

#Preview {
    NavigationStack { WrappedView(viewModel: UseCases.preview.makeWrappedViewModel()) }
        .environment(Router())
}
