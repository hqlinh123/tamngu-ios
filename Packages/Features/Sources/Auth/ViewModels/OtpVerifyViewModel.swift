import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class OtpVerifyViewModel {
    public let email: String
    public var otp = ""
    public var password = ""
    public private(set) var resendIn = 42
    public private(set) var state: ViewState = .idle
    public var errorMessage: String? { state.errorMessage }
    public var canSubmit: Bool { otp.count == 6 && !state.isLoading }

    private let resetPasswordUseCase: ResetPasswordUseCase
    private let sendResetCodeUseCase: SendResetCodeUseCase

    public init(email: String, resetPassword: ResetPasswordUseCase, sendResetCode: SendResetCodeUseCase) {
        self.email = email
        self.resetPasswordUseCase = resetPassword
        self.sendResetCodeUseCase = sendResetCode
    }

    public func startResendCountdown() async {
        while resendIn > 0 && !Task.isCancelled {
            try? await Task.sleep(for: .seconds(1))
            resendIn -= 1
        }
    }

    public func resend() async {
        guard resendIn == 0 else { return }
        try? await sendResetCodeUseCase.execute(email: email)
        resendIn = 60
        await startResendCountdown()
    }

    public func resetPassword() async -> Bool {
        state = .loading
        do {
            try await resetPasswordUseCase.execute(email: email, code: otp, newPassword: password)
            state = .loaded
            return true
        } catch {
            state = .failed(ErrorMessage.from(error))
            return false
        }
    }
}
