import SwiftUI
import PresentationKit

public struct OtpVerifyView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: OtpVerifyViewModel
    @FocusState private var focused: Bool
    public init(viewModel: OtpVerifyViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScreenWithFooter(spacing: 20) {
            TNCircleButton(.back, label: "Quay lại") { router.pop() }
            VStack(alignment: .leading, spacing: 8) {
                Text("Nhập mã 6 số").font(TNFont.ui(28, .bold))
                (Text("Mã đã gửi tới ").foregroundStyle(TNColor.ink3) + Text(viewModel.email).bold() + Text(". Mã có hiệu lực trong 10 phút.").foregroundStyle(TNColor.ink3))
                    .font(TNFont.ui(15))
            }
            ZStack {
                TextField("", text: $viewModel.otp).keyboardType(.numberPad).textContentType(.oneTimeCode)
                    .focused($focused).opacity(0.01)
                    .onChange(of: viewModel.otp) { _, v in viewModel.otp = String(v.filter(\.isNumber).prefix(6)) }
                HStack(spacing: 8) {
                    ForEach(0..<6, id: \.self) { i in
                        let ch = i < viewModel.otp.count ? String(Array(viewModel.otp)[i]) : ""
                        Text(ch).font(TNFont.ui(24, .bold))
                            .frame(maxWidth: .infinity, minHeight: 58)
                            .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(i == viewModel.otp.count ? TNColor.en : TNColor.lineStrong, lineWidth: i == viewModel.otp.count ? 2 : 1))
                    }
                }
                .onTapGesture { focused = true }
            }
            .accessibilityElement().accessibilityLabel("Mã xác nhận, đã nhập \(viewModel.otp.count) trên 6 số")
            (Text("Chưa nhận được mã? ").foregroundStyle(TNColor.ink3) + Text("Gửi lại sau 0:\(String(format: "%02d", viewModel.resendIn))").fontWeight(.semibold).foregroundStyle(TNColor.ink2))
                .font(TNFont.ui(14))
            TNTextField("Mật khẩu mới", placeholder: "Ít nhất 8 ký tự", text: $viewModel.password, secure: true).textContentType(.newPassword)
            Button("Đặt lại mật khẩu") {
                Task { if await viewModel.resetPassword() { router.authFlow = [.login] } }
            }
            .buttonStyle(.tnPrimary).disabled(!viewModel.canSubmit)
            if let e = viewModel.errorMessage { Text(e).font(TNFont.ui(13)).foregroundStyle(TNColor.jaInk) }
        } footer: {
            Text("Kiểm tra cả hộp thư Spam nếu không thấy email.").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
        }
        .padding(.horizontal, 4)
        .tnScreen()
        .task {
            focused = true
            await viewModel.startResendCountdown()
        }
    }
}

#Preview {
    NavigationStack { OtpVerifyView(viewModel: UseCases.preview.makeOtpVerifyViewModel(email: "ban@email.com")) }
        .environment(Router())
}
