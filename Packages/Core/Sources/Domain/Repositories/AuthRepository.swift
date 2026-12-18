import Foundation

/// Tầng Domain chỉ khai báo "cần gì"; tầng Data hiện thực (API thật hoặc dữ liệu mẫu).
public protocol AuthRepository: Sendable {
    func signIn(email: String, password: String) async throws -> UserProfile
    func signUp(name: String, email: String, password: String, dailyGoal: Int) async throws -> UserProfile
    func sendResetCode(email: String) async throws
    func resetPassword(email: String, code: String, newPassword: String) async throws
    func signOut() async
}
