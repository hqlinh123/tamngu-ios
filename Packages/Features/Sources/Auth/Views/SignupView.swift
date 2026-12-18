import SwiftUI
import PresentationKit

public struct SignupView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: SignupViewModel
    public init(viewModel: SignupViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScreenWithFooter(spacing: 0) {
            HStack {
                TNCircleButton(.back, label: "Quay lại") { router.pop() }
                Spacer()
                HStack(spacing: 6) { ForEach(0..<3, id: \.self) { i in Capsule().fill(i == 0 ? TNColor.ink : TNColor.lineStrong).frame(width: 24, height: 6) } }
                    .accessibilityLabel("Bước 1 trên 3")
                Spacer()
                Color.clear.frame(width: 44, height: 44)
            }
            Text("Tạo tài khoản").font(TNFont.ui(28, .bold)).padding(.top, 20)
            Text("Một tài khoản cho cả ba ngôn ngữ.").font(TNFont.ui(15)).foregroundStyle(TNColor.ink3).padding(.top, 6)
            VStack(alignment: .leading, spacing: 12) {
                TNTextField("Họ và tên", placeholder: "Nguyễn Văn A", text: $viewModel.name, height: 48).textContentType(.name)
                TNTextField("Email", placeholder: "ban@email.com", text: $viewModel.email, height: 48)
                    .textContentType(.emailAddress).keyboardType(.emailAddress).textInputAutocapitalization(.never)
                TNTextField("Mật khẩu", placeholder: "Ít nhất 8 ký tự", text: $viewModel.password, secure: true, focused: true, height: 48)
                    .textContentType(.newPassword)
                HStack(spacing: 6) {
                    ForEach(0..<3, id: \.self) { i in Capsule().fill(i < viewModel.strength ? TNColor.success : TNColor.lineStrong).frame(height: 5) }
                    Text(["Yếu", "Yếu", "Khá mạnh", "Mạnh"][viewModel.strength]).font(TNFont.ui(12, .semibold)).foregroundStyle(TNColor.successInk)
                }
            }
            .padding(.top, 20)
            Text("Mục tiêu mỗi ngày").font(TNFont.ui(14, .medium)).padding(.top, 18).padding(.bottom, 8)
            HStack(spacing: 8) {
                ForEach([5, 10, 20, 30], id: \.self) { m in
                    Button { viewModel.dailyGoal = m } label: {
                        Text("\(m) phút").font(TNFont.ui(14, viewModel.dailyGoal == m ? .semibold : .regular))
                            .foregroundStyle(viewModel.dailyGoal == m ? TNColor.onInverse : TNColor.ink)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(viewModel.dailyGoal == m ? TNColor.inverse : TNColor.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(viewModel.dailyGoal == m ? .clear : TNColor.lineStrong))
                    }
                    .buttonStyle(.plain)
                }
            }
            Toggle(isOn: $viewModel.acceptedTerms) {
                Text("Tôi đồng ý với Điều khoản sử dụng và Chính sách quyền riêng tư.").font(TNFont.ui(13)).foregroundStyle(TNColor.ink2)
            }
            .toggleStyle(CheckboxStyle()).padding(.top, 16)
            if let e = viewModel.errorMessage { Text(e).font(TNFont.ui(13)).foregroundStyle(TNColor.jaInk).padding(.top, 10) }
        } footer: {
            Button("Tạo tài khoản") { Task { if await viewModel.signUp() { router.enterApp() } } }
                .buttonStyle(.tnPrimary).disabled(!viewModel.canSubmit)
            HStack(spacing: 10) {
                SocialButton(title: "Apple", icon: .apple) {}
                SocialButton(title: "Google", letter: "G") {}
            }
            HStack(spacing: 4) {
                Text("Đã có tài khoản?").foregroundStyle(TNColor.ink3)
                Button("Đăng nhập") { router.push(.login) }.fontWeight(.semibold).foregroundStyle(TNColor.enText)
            }
            .font(TNFont.ui(14))
        }
        .tnScreen()
    }
}

#Preview {
    NavigationStack { SignupView(viewModel: UseCases.preview.makeSignupViewModel()) }
        .environment(Router())
}
