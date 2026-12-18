import SwiftUI
import PresentationKit

public struct TutorBookingView: View {
    @Environment(Router.self) private var router
    @Environment(\.openURL) private var openURL
    @State private var viewModel: TutorBookingViewModel
    public init(viewModel: TutorBookingViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScreenWithFooter(spacing: 12) {
            TNHeader("Đặt lịch học", size: 19, onBack: { router.pop() })
            HStack(spacing: 12) {
                InitialAvatar(viewModel.tutor.initial, tone: viewModel.tutor.language.tone, size: 44)
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(viewModel.tutor.name) · IELTS Speaking").font(TNFont.ui(15, .bold))
                    Text("Video 1-1 · 50 phút").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
                }
            }
            HStack(spacing: 6) {
                ForEach(viewModel.dates.indices, id: \.self) { i in
                    Button { viewModel.day = i } label: {
                        VStack(spacing: 2) { Text(viewModel.label(i).weekday).font(TNFont.ui(11, .semibold)); Text(viewModel.label(i).day).font(TNFont.ui(17, .bold)) }
                            .foregroundStyle(viewModel.day == i ? .white : TNColor.ink).frame(maxWidth: .infinity, minHeight: 62)
                            .background(viewModel.day == i ? TNColor.en : TNColor.surface, in: RoundedRectangle(cornerRadius: 14))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(viewModel.day == i ? .clear : TNColor.lineStrong))
                    }
                    .buttonStyle(.plain)
                }
            }
            if viewModel.slots.isEmpty {
                Text("Giáo viên chưa mở lịch ngày này. Chọn ngày khác nhé.").font(TNFont.ui(14)).foregroundStyle(TNColor.ink3)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                ForEach(viewModel.slots, id: \.time) { s in
                    Button { if s.available { viewModel.slot = s.time } } label: {
                        Text(s.time).font(TNFont.ui(14, viewModel.slot == s.time ? .bold : .regular)).strikethrough(!s.available)
                            .foregroundStyle(!s.available ? TNColor.disabled : (viewModel.slot == s.time ? .white : TNColor.ink))
                            .frame(maxWidth: .infinity, minHeight: 42)
                            .background(!s.available ? TNColor.subtle : (viewModel.slot == s.time ? TNColor.en : TNColor.surface), in: RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(s.available && viewModel.slot != s.time ? TNColor.lineStrong : .clear))
                    }
                    .buttonStyle(.plain).disabled(!s.available)
                }
            }
            if let e = viewModel.errorMessage { Text(e).font(TNFont.ui(13)).foregroundStyle(TNColor.jaInk) }
            TNSectionTitle("Thanh toán")
            VStack(spacing: 8) {
                ForEach(LocalPaymentMethod.allCases, id: \.self) { m in
                    Button { viewModel.method = m } label: {
                        HStack(spacing: 12) {
                            TNIconBox(icon(m), tone: tone(m))
                            VStack(alignment: .leading, spacing: 0) { Text(m.rawValue).font(TNFont.ui(15, .semibold)); Text(m.detail).font(TNFont.ui(12)).foregroundStyle(TNColor.ink3) }
                            Spacer()
                            TNRadio(viewModel.method == m)
                        }
                        .foregroundStyle(TNColor.ink).padding(.horizontal, 14).padding(.vertical, 12)
                        .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(viewModel.method == m ? TNColor.en : TNColor.lineStrong, lineWidth: viewModel.method == m ? 2 : 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        } footer: {
            HStack {
                Text(viewModel.summary).font(TNFont.ui(14)).foregroundStyle(TNColor.ink2)
                Spacer()
                Text("[GIÁ BUỔI HỌC]").font(TNFont.ui(18, .bold))
            }
            Button { Task { if let url = await viewModel.pay() { openURL(url) } } } label: {
                if viewModel.paying { ProgressView().tint(TNColor.onInverse) } else { Text("Thanh toán & đặt lịch") }
            }
            .buttonStyle(.tnPrimary)
            Text("Huỷ miễn phí trước buổi học 12 giờ").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
        }
        .tnScreen()
        .task { await viewModel.load() }
    }

    private func icon(_ m: LocalPaymentMethod) -> TNIcon { m == .vnpayQR ? .qr : (m == .card ? .card : .wallet) }
    private func tone(_ m: LocalPaymentMethod) -> TNTone {
        switch m { case .momo: return .ja; case .zaloPay: return .en; case .vnpayQR: return .zh; case .card: return .neutral }
    }
}

#Preview {
    NavigationStack { TutorBookingView(viewModel: UseCases.preview.makeTutorBookingViewModel(id: "minh-anh")) }
        .environment(Router())
}
