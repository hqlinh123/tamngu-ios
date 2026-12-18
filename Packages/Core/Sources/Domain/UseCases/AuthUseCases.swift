import Foundation

/// Kiểm tra dữ liệu nhập dùng chung cho các UseCase tài khoản
public enum CredentialValidator {
    public static func isValidEmail(_ email: String) -> Bool {
        email.range(of: #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#, options: .regularExpression) != nil
    }
    /// Độ mạnh mật khẩu 0…3
    public static func strength(of password: String) -> Int {
        var s = 0
        if password.count >= 8 { s += 1 }
        if password.rangeOfCharacter(from: .decimalDigits) != nil { s += 1 }
        if password.rangeOfCharacter(from: .uppercaseLetters) != nil || password.count >= 12 { s += 1 }
        return s
    }
}

public struct SignInUseCase: Sendable {
    public let auth: AuthRepository
    public func execute(email: String, password: String) async throws -> UserProfile {
        let email = email.trimmingCharacters(in: .whitespaces)
        guard CredentialValidator.isValidEmail(email) else { throw DomainError.invalidEmail }
        guard !password.isEmpty else { throw DomainError.emptyField("Mật khẩu") }
        return try await auth.signIn(email: email, password: password)
    }
    public init(auth: AuthRepository) { self.auth = auth }
}

public struct SignUpUseCase: Sendable {
    public let auth: AuthRepository
    public func execute(name: String, email: String, password: String, dailyGoal: Int, acceptedTerms: Bool) async throws -> UserProfile {
        let name = name.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { throw DomainError.emptyField("Họ và tên") }
        guard CredentialValidator.isValidEmail(email) else { throw DomainError.invalidEmail }
        guard password.count >= 8 else { throw DomainError.weakPassword }
        guard acceptedTerms else { throw DomainError.termsNotAccepted }
        return try await auth.signUp(name: name, email: email, password: password, dailyGoal: dailyGoal)
    }
    public init(auth: AuthRepository) { self.auth = auth }
}

public struct SendResetCodeUseCase: Sendable {
    public let auth: AuthRepository
    public func execute(email: String) async throws {
        guard CredentialValidator.isValidEmail(email) else { throw DomainError.invalidEmail }
        try await auth.sendResetCode(email: email)
    }
    public init(auth: AuthRepository) { self.auth = auth }
}

public struct ResetPasswordUseCase: Sendable {
    public let auth: AuthRepository
    public func execute(email: String, code: String, newPassword: String) async throws {
        guard code.count == 6, code.allSatisfy(\.isNumber) else { throw DomainError.invalidCode }
        guard newPassword.count >= 8 else { throw DomainError.weakPassword }
        try await auth.resetPassword(email: email, code: code, newPassword: newPassword)
    }
    public init(auth: AuthRepository) { self.auth = auth }
}

public struct SignOutUseCase: Sendable {
    public let auth: AuthRepository
    public func execute() async { await auth.signOut() }
    public init(auth: AuthRepository) { self.auth = auth }
}
