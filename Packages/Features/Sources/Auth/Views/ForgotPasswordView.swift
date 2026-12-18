import SwiftUI
import PresentationKit

public struct ForgotPasswordView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: ForgotPasswordViewModel
    public init(viewModel: ForgotPasswordViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScreenWithFooter(spacing: 20) {
            TNCircleButton(.back, label: "Quay lại") { router.pop() }
            TNIconBox(.mail, tone: .en, size: 64, radius: 20)
            VStack(alignment: .leading, spacing: 8) {
                Text("Quên mật khẩu?").font(TNFont.ui(28, .bold))
                Text("Nhập email đã đăng ký, chúng tôi sẽ gửi mã 6 số để bạn đặt lại mật khẩu.")
                    .font(TNFont.ui(15)).foregroundStyle(TNColor.ink3)
            }
            TNTextField("Email", placeholder: "ban@email.com", text: $viewModel.email, focused: true)
                .textContentType(.emailAddress).keyboardType(.emailAddress).textInputAutocapitalization(.never)
            Button("Gửi mã xác nhận") { Task { if await viewModel.sendCode() { router.push(.otpVerify(email: viewModel.email)) } } }
                .buttonStyle(.tnPrimary)
            if let e = viewModel.errorMessage { Text(e).font(TNFont.ui(13)).foregroundStyle(TNColor.jaInk) }
        } footer: {
            HStack(spacing: 4) {
                Text("Nhớ ra rồi?").foregroundStyle(TNColor.ink3)
                Button("Đăng nhập") { router.pop() }.fontWeight(.semibold).foregroundStyle(TNColor.enText)
            }
            .font(TNFont.ui(14))
        }
        .padding(.horizontal, 4)
        .tnScreen()
    }
}

#Preview {
    NavigationStack { ForgotPasswordView(viewModel: UseCases.preview.makeForgotPasswordViewModel()) }
        .environment(Router())
}
