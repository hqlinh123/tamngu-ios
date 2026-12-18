import Foundation
import Domain

/// Đăng ký / đăng nhập bằng tài khoản Tam Ngữ (POST /v1/auth/*). Token lưu Keychain.
/// Tiến độ học trên máy (kể cả lúc chưa có tài khoản) được gộp vào tài khoản ngay sau khi đăng nhập.
public struct RemoteAuthRepository: AuthRepository {
    let api: APIClient
    let store: ProgressStore
    let sync: ProgressSync
    let profile: @Sendable () async throws -> UserProfile

    public init(api: APIClient, store: ProgressStore, sync: ProgressSync, profile: @escaping @Sendable () async throws -> UserProfile) {
        self.api = api; self.store = store; self.sync = sync; self.profile = profile
    }

    public func signIn(email: String, password: String) async throws -> UserProfile {
        let s: SessionDTO = try await api.post("auth/sign-in", body: SignInBody(email: email.trimmingCharacters(in: .whitespaces).lowercased(), password: password))
        return try await start(s)
    }

    public func signUp(name: String, email: String, password: String, dailyGoal: Int) async throws -> UserProfile {
        let languages = await store.load().languages.map(\.rawValue)
        let s: SessionDTO = try await api.post("auth/sign-up", body: SignUpBody(name: name, email: email.trimmingCharacters(in: .whitespaces).lowercased(),
                                                                                password: password, dailyGoalMinutes: dailyGoal, languages: languages))
        return try await start(s)
    }

    private func start(_ s: SessionDTO) async throws -> UserProfile {
        api.tokens.save(s.accessToken)
        try await store.update { s.user.apply(to: &$0) }
        // Mất mạng giữa chừng thì lần mở app sau đồng bộ tiếp
        _ = try? await sync.syncNow()
        return try await profile()
    }

    public func sendResetCode(email: String) async throws {
        let _: APIClient.Empty = try await api.post("auth/reset-code", body: EmailBody(email: email.lowercased()))
    }

    public func resetPassword(email: String, code: String, newPassword: String) async throws {
        let _: APIClient.Empty = try await api.post("auth/reset-password", body: ResetBody(email: email.lowercased(), code: code, newPassword: newPassword))
    }

    public func signOut() async {
        _ = try? await sync.syncNow()
        api.tokens.clear()
        await sync.reset()
        // Không để tiến độ của tài khoản này lẫn sang người đăng nhập sau
        _ = try? await store.update { $0 = LearnerProgress() }
    }
}
