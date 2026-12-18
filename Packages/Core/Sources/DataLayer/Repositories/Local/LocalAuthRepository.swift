import Foundation
import Domain

/// Tài khoản cục bộ cho giai đoạn 1 (chạy offline): lưu tên, email, mục tiêu học vào tiến độ trên máy.
/// Không lưu mật khẩu. Giai đoạn 2 sẽ thay bằng RemoteAuthRepository (NestJS).
public struct LocalAuthRepository: AuthRepository {
    let store: ProgressStore
    let profile: @Sendable () async throws -> UserProfile

    public init(store: ProgressStore, profile: @escaping @Sendable () async throws -> UserProfile) {
        self.store = store; self.profile = profile
    }

    public func signIn(email: String, password: String) async throws -> UserProfile {
        let mail = email.lowercased()
        try await store.update { p in
            if p.email.isEmpty { p.email = mail; p.name = String(mail.split(separator: "@").first ?? "Bạn") }
        }
        return try await profile()
    }

    public func signUp(name: String, email: String, password: String, dailyGoal: Int) async throws -> UserProfile {
        let mail = email.lowercased()
        try await store.update { p in
            p.name = name; p.email = mail; p.dailyGoalMinutes = dailyGoal
        }
        return try await profile()
    }

    /// Cần máy chủ gửi email (giai đoạn 2)
    public func sendResetCode(email: String) async throws { throw DomainError.offline }
    public func resetPassword(email: String, code: String, newPassword: String) async throws { throw DomainError.offline }

    public func signOut() async {}
}
