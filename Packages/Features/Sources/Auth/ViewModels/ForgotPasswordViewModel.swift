import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class ForgotPasswordViewModel {
    public var email = ""
    public private(set) var state: ViewState = .idle
    public var errorMessage: String? { state.errorMessage }

    private let sendResetCodeUseCase: SendResetCodeUseCase
    public init(sendResetCode: SendResetCodeUseCase) { self.sendResetCodeUseCase = sendResetCode }

    public func sendCode() async -> Bool {
        state = .loading
        do {
            try await sendResetCodeUseCase.execute(email: email)
            state = .loaded
            return true
        } catch {
            state = .failed(ErrorMessage.from(error))
            return false
        }
    }
}
