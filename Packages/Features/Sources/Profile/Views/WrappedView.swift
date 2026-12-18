import SwiftUI
import PresentationKit

public struct WrappedView: View {
    @Environment(Router.self) private var router
    public init() {}
    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 4) { ForEach(0..<5, id: \.self) { i in Capsule().fill(.white.opacity(i < 2 ? 1 : 0.35)).frame(height: 4) } }
            HStack {
                Spacer()
                Button { router.pop() } label: { Image(.close).font(.system(size: 20, weight: .semibold)).frame(width: 44, height: 44) }
                    .accessibilityLabel("Đóng")
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("2026").font(TNFont.ui(96, .bold)).tracking(-3)
                Text("năm học ngoại ngữ của Linh").font(TNFont.ui(22, .semibold))
            }
            card("4 200 từ", "đã học, trên cả 3 ngôn ngữ")
            HStack(spacing: 12) { card("21:00", "giờ học yêu thích"); card("52%", "thời gian cho tiếng Nhật") }
            card("勉強", "từ bạn ôn nhiều nhất · học tập (Nhật)", font: TNFont.jp(30))
            Spacer()
            ShareLink(item: "Năm 2026 mình học 4 200 từ với Tam Ngữ! tamngu.vn") {
                TNIconLabel("Chia sẻ lên Story", icon: .share)
            }
            .buttonStyle(TNPrimaryButtonStyle(background: .white, foreground: Color(hex: 0x101626)))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20).padding(.bottom, 8)
        .background(TNColor.en.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }
    private func card(_ big: String, _ label: String, font: Font = TNFont.ui(30, .bold)) -> some View {
        VStack(alignment: .leading, spacing: 4) { Text(big).font(font); Text(label).font(TNFont.ui(14)).foregroundStyle(Color(hex: 0x3D4250)) }
            .foregroundStyle(Color(hex: 0x101626)).tnCard(.white, padding: 16)
    }
}

#Preview {
    NavigationStack { WrappedView() }
        .environment(Router())
}
