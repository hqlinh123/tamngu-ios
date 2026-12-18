import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class LoginViewModel {
    public var email = ""
    public var password = ""
    public private(set) var state: ViewState = .idle
    public var isLoading: Bool { state.isLoading }
    public var errorMessage: String? { state.errorMessage }

    private let signInUseCase: SignInUseCase
    public init(signIn: SignInUseCase) { self.signInUseCase = signIn }

    /// Trả về true khi đăng nhập thành công để View điều hướng vào app
    public func signIn() async -> Bool {
        state = .loading
        do {
            _ = try await signInUseCase.execute(email: email, password: password)
            state = .loaded
            return true
        } catch {
            state = .failed(ErrorMessage.from(error))
            return false
        }
    }
}
