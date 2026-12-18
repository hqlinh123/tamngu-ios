import SwiftUI
import PresentationKit

public struct LoginView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: LoginViewModel
    @State private var showPassword = false
    public init(viewModel: LoginViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScreenWithFooter(spacing: 0) {
            HStack(spacing: 12) {
                TNLogo(size: 52)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Tam Ngữ").font(TNFont.ui(20, .bold))
                    Text("Anh · Nhật · Trung trong một app").font(TNFont.ui(13)).foregroundStyle(TNColor.ink3)
                }
            }
            .padding(.top, 8)
            Text("Chào mừng trở lại").font(TNFont.ui(28, .bold)).padding(.top, 40)
            Text("Đăng nhập để giữ chuỗi học của bạn.").font(TNFont.ui(15)).foregroundStyle(TNColor.ink3).padding(.top, 8)
            VStack(alignment: .leading, spacing: 14) {
                TNTextField("Email", placeholder: "ban@email.com", text: $viewModel.email)
                    .textContentType(.emailAddress).keyboardType(.emailAddress).textInputAutocapitalization(.never)
                ZStack(alignment: .trailing) {
                    TNTextField("Mật khẩu", placeholder: "Mật khẩu", text: $viewModel.password, secure: !showPassword, focused: true)
                        .textContentType(.password)
                    Button { showPassword.toggle() } label: { Image(.eye).foregroundStyle(TNColor.ink3).frame(width: 44, height: 44) }
                        .accessibilityLabel(showPassword ? "Ẩn mật khẩu" : "Hiện mật khẩu").padding(.top, 26).padding(.trailing, 4)
                }
                HStack { Spacer(); Button("Quên mật khẩu?") { router.push(.forgotPassword) }.font(TNFont.ui(14, .semibold)).foregroundStyle(TNColor.enText) }
            }
            .padding(.top, 28)
            HStack(spacing: 10) {
                Button {
                    Task { if await viewModel.signIn() { router.enterApp() } }
                } label: { if viewModel.isLoading { ProgressView().tint(TNColor.onInverse) } else { Text("Đăng nhập") } }
                    .buttonStyle(.tnPrimary)
                Button { Task { if await viewModel.signIn() { router.enterApp() } } } label: {
                    Image(.faceID).font(.system(size: 24)).frame(width: 54, height: 54)
                        .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(TNColor.lineStrong))
                }
                .buttonStyle(.plain).accessibilityLabel("Đăng nhập bằng Face ID")
            }
            .padding(.top, 16)
            OrDivider().padding(.top, 22)
            VStack(spacing: 10) {
                SocialButton(title: "Tiếp tục với Apple", icon: .apple) { }
                SocialButton(title: "Tiếp tục với Google", letter: "G") { }
            }
            .padding(.top, 22)
            if let e = viewModel.errorMessage { Text(e).font(TNFont.ui(13)).foregroundStyle(TNColor.jaInk).padding(.top, 10) }
        } footer: {
            HStack(spacing: 4) {
                Text("Chưa có tài khoản?").foregroundStyle(TNColor.ink3)
                Button("Đăng ký") { router.push(.signup) }.fontWeight(.semibold).foregroundStyle(TNColor.enText)
            }
            .font(TNFont.ui(14))
        }
        .tnScreen()
    }
}

#Preview {
    NavigationStack { LoginView(viewModel: UseCases.preview.makeLoginViewModel()) }
        .environment(Router())
}
