import SwiftUI
import PresentationKit

public struct TutorsView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: TutorsViewModel
    public init(viewModel: TutorsViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScroll(spacing: 12) {
            TNHeader("Học 1-1 với giáo viên", size: 19, onBack: { router.pop() })
            HStack(spacing: 8) {
                TNChip("Tất cả", selected: viewModel.filter == nil) { viewModel.filter = nil }
                ForEach(Language.allCases) { l in TNChip(l.shortName, selected: viewModel.filter == l) { viewModel.filter = l } }
            }
            HStack(spacing: 12) {
                TNIconBox(.video, tone: .en, size: 40, radius: 12)
                (Text("Giáo viên thật, học qua video 1-1. ").bold() + Text("Thanh toán từng buổi bằng MoMo, ZaloPay, VNPay hoặc thẻ."))
                    .font(TNFont.ui(13)).foregroundStyle(TNColor.enInk)
            }
            .tnCard(TNColor.enTint, vertical: 12, horizontal: 14)
            ForEach(viewModel.tutors) { t in
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .top, spacing: 12) {
                        InitialAvatar(t.initial, tone: t.language.tone, size: 56)
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(t.name).font(TNFont.ui(16, .bold)); Spacer()
                                HStack(spacing: 3) { Image(.star); Text(String(format: "%.1f", t.rating)) }.font(TNFont.ui(13, .bold)).foregroundStyle(TNColor.warningInk)
                            }
                            Text(t.headline).font(TNFont.ui(13)).foregroundStyle(TNColor.ink2)
                            TNFlowLayout(spacing: 4) {
                                ForEach(t.tags, id: \.self) { tag in
                                    Text(tag).font(TNFont.ui(11, .semibold)).foregroundStyle(TNColor.ink2).padding(.horizontal, 8).padding(.vertical, 3)
                                        .background(TNColor.subtle, in: RoundedRectangle(cornerRadius: 8))
                                }
                            }
                        }
                    }
                    HStack {
                        (Text(t.priceLabel).font(TNFont.ui(15, .bold)) + Text(" / 50 phút").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3))
                        Spacer()
                        Button("Đặt lịch") { router.push(.tutorBooking(id: t.id)) }.buttonStyle(.tnSmall)
                    }
                }
                .tnCard(vertical: 12, horizontal: 14)
            }
        }
        .tnScreen()
        .task(id: viewModel.filter) { await viewModel.load() }
    }
}

#Preview {
    NavigationStack { TutorsView(viewModel: UseCases.preview.makeTutorsViewModel()) }
        .environment(Router())
}
