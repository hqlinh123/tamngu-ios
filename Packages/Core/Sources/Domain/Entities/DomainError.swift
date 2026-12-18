import Foundation

/// Lỗi mà tầng Presentation được biết. Tầng Data đổi lỗi mạng/HTTP sang các case này,
/// để Presentation không phụ thuộc vào Data.
public enum DomainError: Error, Equatable {
    case invalidEmail
    case weakPassword
    case emptyField(String)
    case termsNotAccepted
    case invalidCode
    case aiLimitReached
    case notFound
    case offline
    case unauthorized
    case server(Int)
}
