import SwiftUI
import UIKit
import PresentationKit

public struct ReferralView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: ReferralViewModel
    public init(viewModel: ReferralViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScroll {
            TNHeader("Mời bạn bè", onBack: { router.pop() })
            VStack(spacing: 10) {
                Image(.gift).font(.system(size: 34)).foregroundStyle(Color(hex: 0x1E44C4)).frame(width: 72, height: 72).background(.white, in: Circle())
                Text("Mời 1 bạn, cả hai nhận 7 ngày Premium").font(TNFont.ui(22, .bold)).multilineTextAlignment(.center)
                Text("Bạn bè tải app và học xong bài đầu tiên là cả hai được cộng ngày.").font(TNFont.ui(14)).multilineTextAlignment(.center)
            }
            .foregroundStyle(.white).frame(maxWidth: .infinity).padding(20)
            .background(TNColor.en, in: RoundedRectangle(cornerRadius: TNRadius.hero, style: .continuous))
            HStack(spacing: 10) {
                Text(viewModel.code).font(TNFont.ui(22, .bold)).tracking(2.5).frame(maxWidth: .infinity, alignment: .leading)
                Button { UIPasteboard.general.string = viewModel.code; viewModel.markCopied() } label: { TNIconLabel(viewModel.copied ? "Đã chép" : "Sao chép", icon: .copy) }
                    .buttonStyle(TNPrimaryButtonStyle(height: 44)).frame(width: 130)
            }
            .padding(.leading, 16).padding(8)
            .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(TNColor.disabled, style: StrokeStyle(lineWidth: 2, dash: [6, 4])))
            HStack {
                ForEach([("Zalo", TNIcon.send, TNTone.en), ("Messenger", .send, .ja), ("Tin nhắn", .mail, .success)], id: \.0) { s in
                    ShareLink(item: viewModel.shareURL) {
                        VStack(spacing: 6) { TNIconBox(s.1, tone: s.2, size: 52, radius: 16); Text(s.0).font(TNFont.ui(12, .semibold)) }.frame(maxWidth: .infinity)
                    }
                }
                ShareLink(item: viewModel.shareURL) {
                    VStack(spacing: 6) { TNIconBox(.share, tone: .neutral, size: 52, radius: 16); Text("Thêm").font(TNFont.ui(12, .semibold)) }.frame(maxWidth: .infinity)
                }
            }
            .foregroundStyle(TNColor.ink)
            VStack(alignment: .leading, spacing: 8) {
                HStack { Text("Đã mời 2 / 5 bạn").font(TNFont.ui(15, .bold)); Spacer(); Text("+14 ngày").font(TNFont.ui(13, .bold)).foregroundStyle(TNColor.successInk) }
                TNProgressBar(0.4, color: TNColor.success, height: 8)
                Text("Mời đủ 5 bạn để mở huy hiệu \"Đại sứ Tam Ngữ\"").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
            }
            .tnCard()
            TNGroup {
                TNRow("Minh", subtitle: "Đã học bài đầu · +7 ngày", leading: { InitialAvatar("M", tone: .en) }, trailing: { Image(.check).foregroundStyle(TNColor.success) })
                TNRow("Hà", subtitle: "Đã tải app · chờ học bài đầu", leading: { InitialAvatar("H", tone: .warning) }, trailing: {
                    Text("Đang chờ").font(TNFont.ui(12, .semibold)).foregroundStyle(TNColor.warningInk) })
            }
        }
        .tnScreen()
        .task { await viewModel.load() }
    }
}

#Preview {
    NavigationStack { ReferralView(viewModel: UseCases.preview.makeReferralViewModel()) }
        .environment(Router())
}
