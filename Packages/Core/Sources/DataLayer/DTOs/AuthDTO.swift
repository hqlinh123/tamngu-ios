import Foundation
import Domain

struct SignInRequestDTO: Encodable { let email: String; let password: String }
struct SignUpRequestDTO: Encodable { let name: String; let email: String; let password: String; let dailyGoalMinutes: Int }
struct EmailRequestDTO: Encodable { let email: String }
struct ResetPasswordRequestDTO: Encodable { let email: String; let code: String; let newPassword: String }
struct EmptyDTO: Codable {}

struct UserDTO: Decodable {
    let name: String
    let email: String
    let createdAt: String
    let isPremium: Bool
    let premiumUntil: Date?
    let streakDays: Int
    let masteredWords: Int
    let badges: Int
    let dailyGoalMinutes: Int
    let todayMinutes: Int
    let languages: [String]
    let referralCode: String

    func toDomain() -> UserProfile {
        UserProfile(name: name, email: email, since: createdAt, isPremium: isPremium, premiumUntil: premiumUntil,
                    streakDays: streakDays, masteredWords: masteredWords, badges: badges, dailyGoalMinutes: dailyGoalMinutes,
                    todayMinutes: todayMinutes, languages: languages.compactMap(Language.init(rawValue:)), referralCode: referralCode)
    }
}

struct AuthResponseDTO: Decodable {
    let accessToken: String
    let refreshToken: String
    let user: UserDTO
}
