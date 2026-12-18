import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class SignupViewModel {
    public var name = ""
    public var email = ""
    public var password = ""
    public var dailyGoal = 20
    public var acceptedTerms = true
    public private(set) var state: ViewState = .idle
    public var errorMessage: String? { state.errorMessage }

    /// Độ mạnh mật khẩu 0…3 cho thanh hiển thị
    public var strength: Int { CredentialValidator.strength(of: password) }
    public var canSubmit: Bool { acceptedTerms && !state.isLoading }

    private let signUpUseCase: SignUpUseCase
    public init(signUp: SignUpUseCase) { self.signUpUseCase = signUp }

    public func signUp() async -> Bool {
        state = .loading
        do {
            _ = try await signUpUseCase.execute(name: name, email: email, password: password,
                                                dailyGoal: dailyGoal, acceptedTerms: acceptedTerms)
            state = .loaded
            return true
        } catch {
            state = .failed(ErrorMessage.from(error))
            return false
        }
    }
}
