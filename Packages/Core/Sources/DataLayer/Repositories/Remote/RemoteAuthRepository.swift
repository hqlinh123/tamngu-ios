import Foundation
import Domain

/// Hiện thực AuthRepository bằng API thật. Bật trong AppContainer khi backend sẵn sàng.
public struct RemoteAuthRepository: AuthRepository {
    public let api: APIClient
    public let tokens: TokenStore

    public func signIn(email: String, password: String) async throws -> UserProfile {
        let res: AuthResponseDTO = try await api.post(Endpoint.signIn, body: SignInRequestDTO(email: email, password: password))
        tokens.save(res.accessToken)
        return res.user.toDomain()
    }

    public func signUp(name: String, email: String, password: String, dailyGoal: Int) async throws -> UserProfile {
        let res: AuthResponseDTO = try await api.post(Endpoint.signUp,
            body: SignUpRequestDTO(name: name, email: email, password: password, dailyGoalMinutes: dailyGoal))
        tokens.save(res.accessToken)
        return res.user.toDomain()
    }

    public func sendResetCode(email: String) async throws {
        let _: EmptyDTO = try await api.post(Endpoint.resetCode, body: EmailRequestDTO(email: email))
    }

    public func resetPassword(email: String, code: String, newPassword: String) async throws {
        let _: EmptyDTO = try await api.post(Endpoint.resetPassword, body: ResetPasswordRequestDTO(email: email, code: code, newPassword: newPassword))
    }

    public func signOut() async { tokens.clear() }
    public init(api: APIClient, tokens: TokenStore) { self.api = api; self.tokens = tokens }
}
