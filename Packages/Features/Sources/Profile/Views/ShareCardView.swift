import SwiftUI
import PresentationKit

public struct ShareCardView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: ShareCardViewModel
    public init(viewModel: ShareCardViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScroll {
            TNHeader("Chia sẻ thành tích", size: 19, onBack: { router.pop() })
            card.frame(width: 270, height: 440).frame(maxWidth: .infinity)
            HStack(spacing: 8) {
                ForEach(ShareCardViewModel.Template.allCases, id: \.self) { t in
                    Button { viewModel.template = t } label: {
                        HStack(spacing: 6) { RoundedRectangle(cornerRadius: 4).fill(color(t)).frame(width: 12, height: 12); Text(t.rawValue) }
                            .font(TNFont.ui(13, .semibold)).foregroundStyle(TNColor.ink).frame(maxWidth: .infinity, minHeight: 44)
                            .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(viewModel.template == t ? TNColor.en : TNColor.lineStrong, lineWidth: viewModel.template == t ? 2 : 1))
                    }
                    .buttonStyle(.plain)
                }
            }
            HStack(spacing: 10) {
                let image = ImageRenderer(content: card.frame(width: 270, height: 440)).uiImage.map { Image(uiImage: $0) } ?? Image(.share)
                ShareLink(item: image, preview: SharePreview("Tam Ngữ", image: image)) { target("Story TikTok", .share) }
                Button {} label: { target("Lưu ảnh", .image) }.buttonStyle(.plain)
                ShareLink(item: URL(string: "https://tamngu.vn")!) { target("Gửi bạn bè", .send) }
            }
        }
        .tnScreen()
    }

    private func color(_ t: ShareCardViewModel.Template) -> Color { t == .streak ? TNColor.en : (t == .badge ? TNColor.warning : TNColor.zh) }
    private func target(_ t: String, _ i: TNIcon) -> some View {
        VStack(spacing: 4) { Image(i).font(.system(size: 20)); Text(t).font(TNFont.ui(12, .semibold)) }
            .foregroundStyle(TNColor.ink).frame(maxWidth: .infinity, minHeight: 64)
            .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 16)).overlay(RoundedRectangle(cornerRadius: 16).stroke(TNColor.lineStrong))
    }

    private var card: some View {
        ZStack(alignment: .topLeading) {
            color(viewModel.template)
            Text("語").font(TNFont.jp(180)).foregroundStyle(.white.opacity(0.12)).offset(x: 120, y: 130)
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) { TNLogo(size: 38); Text("Tam Ngữ").font(TNFont.ui(14, .bold)) }
                Text(viewModel.template == .streak ? "13" : (viewModel.template == .badge ? "23" : "2026")).font(TNFont.ui(92, .bold)).padding(.top, 36)
                Text(viewModel.template == .streak ? "ngày liên tiếp" : (viewModel.template == .badge ? "huy hiệu" : "năm học của mình")).font(TNFont.ui(22, .bold)).padding(.top, 4)
                Text("Anh · Nhật · Trung, mỗi ngày một chút.").font(TNFont.ui(14)).padding(.top, 8)
                Spacer()
                HStack(spacing: 4) { ForEach(0..<7, id: \.self) { i in Capsule().fill(.white.opacity(i < 5 ? 1 : 0.35)).frame(height: 6) } }
                Text("tamngu.vn · học cùng mình nhé!").font(TNFont.ui(12, .semibold)).padding(.top, 10)
            }
            .padding(24)
        }
        .foregroundStyle(.white)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
}

#Preview {
    NavigationStack { ShareCardView(viewModel: UseCases.preview.makeShareCardViewModel()) }
        .environment(Router())
}
