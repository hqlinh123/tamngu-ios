import SwiftUI
import PresentationKit

public struct PremiumView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: PremiumViewModel
    public init(viewModel: PremiumViewModel) { _viewModel = State(initialValue: viewModel) }

    private let features = ["AI đóng vai & gia sư AI không giới hạn", "Bộ từ & trò chơi tự tạo không giới hạn",
                            "Đề thi thử IELTS · JLPT · HSK", "Tải bài, podcast để học offline", "Không quảng cáo"]

    public var body: some View {
        TNScreenWithFooter {
            HStack {
                TNCircleButton(.close, label: "Đóng", bordered: false) { router.pop() }
                Spacer()
                Button("Khôi phục giao dịch") { Task { await viewModel.restore() } }.font(TNFont.ui(13, .semibold)).foregroundStyle(TNColor.ink2)
            }
            HStack(spacing: 14) {
                TNLogo(size: 38)
                VStack(alignment: .leading, spacing: 2) {
                    (Text("Tam Ngữ ") + Text("Premium").foregroundStyle(TNColor.streakInk)).font(TNFont.ui(26, .bold))
                    Text("Học không giới hạn cả 3 ngôn ngữ").font(TNFont.ui(14)).foregroundStyle(TNColor.ink3)
                }
            }
            VStack(alignment: .leading, spacing: 12) {
                ForEach(features, id: \.self) { f in
                    HStack(spacing: 10) {
                        Image(.check).font(.system(size: 12, weight: .heavy)).foregroundStyle(TNColor.successInk).frame(width: 24, height: 24).background(TNColor.successTint, in: Circle())
                        Text(f).font(TNFont.ui(15))
                    }
                }
            }
            .tnCard()
            VStack(spacing: 12) {
                ForEach(viewModel.plans) { p in
                    Button { viewModel.selected = p.id } label: {
                        HStack(spacing: 12) {
                            TNRadio(viewModel.selected == p.id, color: TNColor.warning)
                            VStack(alignment: .leading, spacing: 0) {
                                Text(p.title).font(TNFont.ui(15, .bold))
                                Text(p.note).font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
                            }
                            Spacer()
                            Text(p.displayPrice).font(TNFont.ui(15, .bold))
                        }
                        .foregroundStyle(TNColor.ink).padding(14)
                        .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(viewModel.selected == p.id ? TNColor.warning : TNColor.lineStrong, lineWidth: viewModel.selected == p.id ? 2 : 1))
                        .overlay(alignment: .topTrailing) {
                            if p.isBestValue {
                                Text("Tiết kiệm nhất").font(TNFont.ui(11, .bold)).foregroundStyle(.white).padding(.horizontal, 8).padding(.vertical, 2)
                                    .background(TNColor.warning, in: RoundedRectangle(cornerRadius: 8)).offset(x: -12, y: -10)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.top, 4)
            if let m = viewModel.message { Text(m).font(TNFont.ui(13)).foregroundStyle(TNColor.warningInk) }
        } footer: {
            Button { Task { if await viewModel.buy() { router.pop() } } } label: {
                if viewModel.purchasing { ProgressView().tint(.white) } else { Text("Bắt đầu dùng thử") }
            }
            .buttonStyle(.tnAccent(TNColor.warning))
            HStack(spacing: 4) {
                Text("Đã có Premium trên tài khoản Tam Ngữ?").foregroundStyle(TNColor.ink2)
                Button("Đăng nhập") { router.authFlow = [.login] }.fontWeight(.semibold).foregroundStyle(TNColor.enText)
            }
            .font(TNFont.ui(13))
            Text("Huỷ trong Cài đặt Apple ID bất cứ lúc nào · Điều khoản · Quyền riêng tư").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3).multilineTextAlignment(.center)
        }
        .tnScreen()
        .task { await viewModel.load() }
    }
}

#Preview {
    NavigationStack { PremiumView(viewModel: UseCases.preview.makePremiumViewModel()) }
        .environment(Router())
}
