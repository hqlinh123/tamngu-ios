import SwiftUI
import PresentationKit

public struct MyPlanView: View {
    @Environment(Router.self) private var router
    @Environment(\.openURL) private var openURL
    @State private var viewModel: MyPlanViewModel
    public init(viewModel: MyPlanViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScroll {
            TNHeader("Gói & hoá đơn", onBack: { router.pop() })
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    TNIconBox(.crown, tone: viewModel.isPremium ? .warning : .neutral, size: 44, radius: 14)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(viewModel.planTitle).font(TNFont.ui(18, .bold))
                        Text(viewModel.planDetail).font(TNFont.ui(13)).foregroundStyle(TNColor.ink3)
                    }
                    Spacer()
                    if viewModel.isPremium {
                        Text("Đang dùng").font(TNFont.ui(12, .bold)).foregroundStyle(TNColor.successInk).padding(.horizontal, 10).padding(.vertical, 4)
                            .background(TNColor.successTint, in: RoundedRectangle(cornerRadius: 8))
                    }
                }
                if let email = viewModel.profile?.email, viewModel.isSignedIn {
                    (Text(viewModel.isPremium ? "Gói gắn với tài khoản " : "Tài khoản ") + Text(email).foregroundStyle(TNColor.enText)
                     + Text(viewModel.isPremium ? ", dùng được trên mọi thiết bị đăng nhập tài khoản này." : "."))
                        .font(TNFont.ui(13)).foregroundStyle(TNColor.ink2)
                } else {
                    Text("Đăng nhập để gói Premium gắn với tài khoản và dùng được trên mọi thiết bị.").font(TNFont.ui(13)).foregroundStyle(TNColor.ink2)
                    Button("Đăng nhập") { router.authFlow = [.login] }.buttonStyle(.tnSmallSoft)
                }
                if !viewModel.isPremium {
                    Button { router.push(.premium) } label: { TNIconLabel("Nâng cấp Premium", icon: .crown) }.buttonStyle(.tnAccent(TNColor.warning, height: 48))
                }
            }
            .tnCard()
            TNGroup {
                Button { Task { await viewModel.restore() } } label: {
                    TNRow("Khôi phục giao dịch App Store", subtitle: viewModel.restoring ? "Đang kiểm tra với App Store…" : nil) { TNIconBox(.refresh, tone: .neutral) }
                }
                .buttonStyle(.plain).disabled(viewModel.restoring)
                Button { if let u = URL(string: "https://apps.apple.com/account/subscriptions") { openURL(u) } } label: {
                    TNRow("Quản lý gói mua qua App Store", subtitle: "Huỷ hoặc đổi gói trong phần Đăng ký của Apple ID") { TNIconBox(.gear, tone: .neutral) }
                }
                .buttonStyle(.plain)
            }
            if let m = viewModel.message { Text(m).font(TNFont.ui(13)).foregroundStyle(TNColor.ink2) }
            TNSectionTitle("Lịch sử thanh toán")
            if viewModel.loadingHistory && viewModel.records.isEmpty {
                ProgressView().frame(maxWidth: .infinity, minHeight: 60)
            } else if viewModel.records.isEmpty {
                Text(viewModel.isSignedIn ? "Chưa có giao dịch nào." : "Đăng nhập để xem giao dịch của tài khoản.")
                    .font(TNFont.ui(14)).foregroundStyle(TNColor.ink3)
            } else {
                TNGroup {
                    ForEach(viewModel.records) { r in
                        TNRow(r.title, subtitle: r.detail, leading: { TNIconBox(r.title.hasPrefix("Premium") ? .crown : .video, tone: r.title.hasPrefix("Premium") ? .warning : .en) },
                              trailing: { Text(r.amount).font(TNFont.ui(14, .bold)) })
                    }
                }
            }
            Text("Biên nhận gói Premium do Apple gửi về email Apple ID của bạn. Biên nhận buổi học 1-1 xem trong ứng dụng MoMo, ZaloPay hoặc VNPay đã dùng để thanh toán.")
                .font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
        }
        .tnScreen()
        .task { await viewModel.load() }
    }
}

#Preview {
    NavigationStack { MyPlanView(viewModel: UseCases.preview.makeMyPlanViewModel()) }
        .environment(Router())
}
