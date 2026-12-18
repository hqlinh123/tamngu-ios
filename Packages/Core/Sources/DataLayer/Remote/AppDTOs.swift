import Foundation
import Domain

// Dữ liệu đúng như backend (`backend/src`) trả về. Mapper đổi sang entity Domain.

public struct AccountDTO: Codable, Sendable, Equatable {
    public let id: String
    public let name: String
    public let email: String
    public let createdAt: Date
    public let isPremium: Bool
    public let premiumUntil: Date?
    public let premiumProductId: String?
    public let streakDays: Int
    public let masteredWords: Int
    public let totalXp: Int
    public let dailyGoalMinutes: Int
    public let languages: [String]
    public let referralCode: String
    public let progressVersion: Int

    /// Ghi thông tin tài khoản vào tiến độ trên máy
    func apply(to p: inout LearnerProgress) {
        p.name = name; p.email = email; p.createdAt = min(p.createdAt, createdAt)
        p.isPremium = isPremium; p.premiumUntil = premiumUntil; p.premiumProductId = premiumProductId; p.referralCode = referralCode
        p.dailyGoalMinutes = dailyGoalMinutes
        let langs = languages.compactMap(Language.init(rawValue:))
        if !langs.isEmpty { p.languages = langs }
    }
}

struct SessionDTO: Decodable { let accessToken: String; let user: AccountDTO }
struct SignUpBody: Encodable { let name: String; let email: String; let password: String; let dailyGoalMinutes: Int; let languages: [String] }
struct SignInBody: Encodable { let email: String; let password: String }
struct EmailBody: Encodable { let email: String }
struct ResetBody: Encodable { let email: String; let code: String; let newPassword: String }
struct PasswordBody: Encodable { let password: String }

struct ProgressEnvelope: Decodable {
    let version: Int
    /// null khi tài khoản chưa từng đồng bộ
    let progress: LearnerProgress?
}
struct PutProgressBody: Encodable { let baseVersion: Int; let progress: LearnerProgress }
struct PutProgressResult: Decodable { let version: Int; let user: AccountDTO }

struct LeaderboardDTO: Decodable {
    struct Entry: Decodable { let rank: Int; let name: String; let xp: Int; let isMe: Bool }
    let week: String
    let entries: [Entry]
}

struct TutorDTO: Decodable {
    let id: String; let name: String; let initial: String; let language: String; let headline: String
    let tags: [String]; let rating: Double; let priceVnd: Int; let sessionMinutes: Int

    func toDomain() -> Tutor {
        Tutor(id: id, name: name, initial: initial, language: Language(rawValue: language) ?? .english, headline: headline, tags: tags,
              rating: rating, priceLabel: "\(VND.format(priceVnd)) / \(sessionMinutes) phút")
    }
}
struct SlotDTO: Decodable { let time: String; let available: Bool }
struct BookingBody: Encodable { let tutorId: String; let day: String; let time: String; let method: String }
struct BookingResult: Decodable { let bookingId: String; let paymentUrl: String }

struct PaymentDTO: Decodable {
    let id: String; let provider: String; let productId: String; let amount: Int; let status: String; let createdAt: Date

    func toDomain() -> PaymentRecord {
        let title: String
        switch productId {
        case let p where p.hasSuffix(".yearly"): title = "Premium · Theo năm"
        case let p where p.hasSuffix(".monthly"): title = "Premium · Theo tháng"
        case let p where p.hasSuffix(".family"): title = "Premium · Gia đình"
        case let p where p.hasPrefix("tutor:"): title = "Buổi học 1-1"
        default: title = productId
        }
        let via = ["appstore": "App Store", "momo": "MoMo", "zalopay": "ZaloPay", "vnpay": "VNPay", "card": "Thẻ"][provider] ?? provider
        let state = status == "REFUNDED" ? " · Đã hoàn tiền" : status == "FAILED" ? " · Thất bại" : ""
        return PaymentRecord(id: id, title: title, detail: "\(VNDate.short(createdAt)) · \(via)\(state)", amount: amount > 0 ? VND.format(amount) : "—")
    }
}

struct QuotaDTO: Decodable { let remaining: Int?; let enabled: Bool }
struct ChatTurnDTO: Codable { let role: String; let text: String; var translation: String? = nil }
struct RoleplayBody: Encodable { let language: String; let scenario: String?; let history: [ChatTurnDTO] }
struct RoleplayResult: Decodable { let messages: [ChatTurnDTO]; let remaining: Int? }
struct TutorBody: Encodable { let question: String; let image: String?; let imageType: String? }
struct TutorResult: Decodable { let message: ChatTurnDTO; let remaining: Int? }

struct AppleBody: Encodable { let signedTransaction: String }

/// Cấu hình app do trang quản trị đặt (GET /v1/config)
public struct RemoteConfigDTO: Codable, Sendable, Equatable {
    public var aiFreeTurnsPerDay: Int
    public var dailyGoalOptions: [Int]
    public var premiumProducts: [String]
    public var maintenanceMessage: String
    public var minAppVersion: String
    public var supportEmail: String
    /// Mẫu câu và cài đặt mặc định nhắc học (trang quản trị)
    public var reminderTemplates: [String: ReminderTemplate]?
    public var reminderDefaults: [ReminderSetting]?

    public var reminderConfig: ReminderConfig {
        ReminderConfig(templates: reminderTemplates ?? ReminderTemplate.defaults, defaults: ReminderSetting.normalized(reminderDefaults ?? ReminderSetting.defaults))
    }

    public static let defaults = RemoteConfigDTO(aiFreeTurnsPerDay: 5, dailyGoalOptions: [10, 20, 30],
        premiumProducts: ["vn.tamngu.premium.yearly", "vn.tamngu.premium.monthly", "vn.tamngu.premium.family"],
        maintenanceMessage: "", minAppVersion: "1.0.0", supportEmail: "hotro@tamngu.vn")
}

enum VND {
    static func format(_ amount: Int) -> String {
        let f = NumberFormatter(); f.numberStyle = .decimal; f.groupingSeparator = "."; f.usesGroupingSeparator = true
        return "\(f.string(from: NSNumber(value: amount)) ?? String(amount))đ"
    }
}

enum VNDate {
    static let zone = TimeZone(identifier: "Asia/Ho_Chi_Minh")!
    /// yyyy-MM-dd theo giờ Việt Nam
    static func dayKey(_ date: Date) -> String {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = zone
        let c = cal.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
    static func short(_ date: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "vi_VN"); f.timeZone = zone; f.dateFormat = "dd/MM/yyyy"
        return f.string(from: date)
    }
}
