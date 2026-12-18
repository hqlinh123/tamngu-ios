import SwiftUI
import PresentationKit

public struct MyPlanView: View {
    @Environment(Router.self) private var router
    @Environment(\.openURL) private var openURL
    @State private var viewModel: MyPlanViewModel
    public init(viewModel: MyPlanViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScreenWithFooter {
            TNHeader("Gói & hoá đơn", onBack: { router.pop() })
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    TNIconBox(.crown, tone: .warning, size: 44, radius: 14)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Premium · Theo năm").font(TNFont.ui(18, .bold))
                        Text("Kích hoạt đến 17/12/2027").font(TNFont.ui(13)).foregroundStyle(TNColor.ink3)
                    }
                    Spacer()
                    Text("Đang dùng").font(TNFont.ui(12, .bold)).foregroundStyle(TNColor.successInk).padding(.horizontal, 10).padding(.vertical, 4)
                        .background(TNColor.successTint, in: RoundedRectangle(cornerRadius: 8))
                }
                Text("Gói gắn với tài khoản linh@email.com, dùng được trên mọi thiết bị.").font(TNFont.ui(13)).foregroundStyle(TNColor.ink2)
            }
            .tnCard()
            TNGroup {
                Button { Task { await viewModel.restore() } } label: { TNRow("Khôi phục giao dịch App Store") { TNIconBox(.refresh, tone: .neutral) } }.buttonStyle(.plain)
                Button { if let u = URL(string: "https://apps.apple.com/account/subscriptions") { openURL(u) } } label: {
                    TNRow("Quản lý gói mua qua App Store", subtitle: "Mở phần Đăng ký trong Cài đặt iPhone") { TNIconBox(.gear, tone: .neutral) }
                }
                .buttonStyle(.plain)
            }
            TNSectionTitle("Lịch sử thanh toán")
            TNGroup {
                ForEach(viewModel.records) { r in
                    TNRow(r.title, subtitle: r.detail, leading: { TNIconBox(r.title.hasPrefix("Premium") ? .crown : .video, tone: r.title.hasPrefix("Premium") ? .warning : .en) },
                          trailing: { Text(r.amount).font(TNFont.ui(14, .bold)) })
                }
            }
        } footer: {
            Button {} label: { TNIconLabel("Tải hoá đơn điện tử", icon: .receipt) }.buttonStyle(.tnOutline)
        }
        .tnScreen()
        .task { await viewModel.load() }
    }
}

#Preview {
    NavigationStack { MyPlanView(viewModel: UseCases.preview.makeMyPlanViewModel()) }
        .environment(Router())
}
