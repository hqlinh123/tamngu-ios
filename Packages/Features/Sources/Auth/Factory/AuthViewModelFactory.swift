import Foundation
import PresentationKit

/// Tạo ViewModel của module này từ UseCases. App và Preview đều gọi qua đây.
@MainActor
extension UseCases {
    public func makeLoginViewModel() -> LoginViewModel { .init(signIn: signIn) }
    public func makeSignupViewModel() -> SignupViewModel { .init(signUp: signUp) }
    public func makeForgotPasswordViewModel() -> ForgotPasswordViewModel { .init(sendResetCode: sendResetCode) }
    public func makeOtpVerifyViewModel(email: String) -> OtpVerifyViewModel {
        .init(email: email, resetPassword: resetPassword, sendResetCode: sendResetCode)
    }
}
