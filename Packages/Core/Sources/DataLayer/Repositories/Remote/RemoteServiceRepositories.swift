import Foundation
import Domain

/// Giáo viên 1-1 và đặt lịch (GET /v1/tutors, POST /v1/bookings). Thanh toán qua MoMo / ZaloPay / VNPay — ngoài Apple, mục 3.1.3(d).
public struct RemoteTutorRepository: TutorRepository {
    let api: APIClient
    public init(api: APIClient) { self.api = api }

    public func tutors(language: Language?) async throws -> [Tutor] {
        try await api.get("tutors", query: language.map { ["language": $0.rawValue] } ?? [:], as: [TutorDTO].self).map { $0.toDomain() }
    }
    public func tutor(id: String) async throws -> Tutor { try await api.get("tutors/\(id)", as: TutorDTO.self).toDomain() }
    public func slots(tutorID: String, day: Date) async throws -> [(time: String, available: Bool)] {
        try await api.get("tutors/\(tutorID)/slots", query: ["day": VNDate.dayKey(day)], as: [SlotDTO].self).map { ($0.time, $0.available) }
    }
    public func createBookingPayment(tutorID: String, day: Date, time: String, method: LocalPaymentMethod) async throws -> URL {
        guard api.isSignedIn else { throw DomainError.signInRequired }
        let code: String
        switch method { case .momo: code = "momo"; case .zaloPay: code = "zalopay"; case .vnpayQR: code = "vnpay"; case .card: code = "card" }
        let r: BookingResult = try await api.post("bookings", body: BookingBody(tutorId: tutorID, day: VNDate.dayKey(day), time: time, method: code))
        guard let url = URL(string: r.paymentUrl) else { throw DomainError.server(0) }
        return url
    }
}

/// Lịch sử giao dịch (GET /v1/me/payments) và cấu hình gói Premium (GET /v1/plans, lưu bản gần nhất để dùng khi mất mạng)
public struct RemoteBillingRepository: BillingRepository {
    let api: APIClient
    let defaults: UserDefaults
    static let catalogKey = "tn.premiumCatalog"
    public init(api: APIClient, defaults: UserDefaults = .standard) { self.api = api; self.defaults = defaults }

    public func history() async throws -> [PaymentRecord] {
        guard api.isSignedIn else { return [] }
        return try await api.get("me/payments", as: [PaymentDTO].self).map { $0.toDomain() }
    }

    public func catalog() async -> PremiumCatalog {
        if let fresh = try? await api.get("plans", as: PremiumCatalog.self) {
            defaults.set(try? JSONEncoder().encode(fresh), forKey: Self.catalogKey)
            return fresh
        }
        return cachedCatalog()
    }

    /// Bản đã lưu, không gọi mạng
    public func cachedCatalog() -> PremiumCatalog {
        defaults.data(forKey: Self.catalogKey).flatMap { try? JSONDecoder().decode(PremiumCatalog.self, from: $0) } ?? .fallback
    }
}

/// AI qua máy chủ (Claude API — khoá API chỉ ở máy chủ). Máy chủ giữ hạn mức lượt miễn phí mỗi ngày.
public struct RemoteAIRepository: AIRepository {
    let api: APIClient
    public init(api: APIClient) { self.api = api }

    public func remainingFreeTurns() async throws -> Int? {
        guard api.isSignedIn else { throw DomainError.signInRequired }
        return try await api.get("ai/quota", as: QuotaDTO.self).remaining
    }

    public func roleplayReply(history: [ChatMessage], language: Language, scenario: String?) async throws -> [ChatMessage] {
        guard api.isSignedIn else { throw DomainError.signInRequired }
        let turns = history.compactMap { m -> ChatTurnDTO? in
            switch m.role { case .user: return ChatTurnDTO(role: "user", text: m.text); case .assistant: return ChatTurnDTO(role: "assistant", text: m.text); case .correction: return nil }
        }.suffix(30)
        let r: RoleplayResult = try await api.post("ai/roleplay", body: RoleplayBody(language: language.rawValue, scenario: scenario, history: Array(turns)))
        return r.messages.map { ChatMessage(role: $0.role == "correction" ? .correction : .assistant, text: $0.text, translation: $0.translation) }
    }

    public func tutorAnswer(question: String, imageData: Data?) async throws -> ChatMessage {
        guard api.isSignedIn else { throw DomainError.signInRequired }
        let r: TutorResult = try await api.post("ai/tutor", body: TutorBody(question: question.isEmpty ? "Giải giúp mình bài trong ảnh." : question,
                                                                          image: imageData?.base64EncodedString(), imageType: imageData == nil ? nil : "image/jpeg"))
        return ChatMessage(role: .assistant, text: r.message.text)
    }
}

/// Bảng xếp hạng tuần từ máy chủ; các số liệu khác tính từ tiến độ (đã đồng bộ) trên máy
public struct AccountUserRepository: UserRepository {
    let local: LocalRepository
    let api: APIClient
    public init(local: LocalRepository, api: APIClient) { self.local = local; self.api = api }

    public func profile() async throws -> UserProfile { try await local.profile() }
    public func languageProgress() async throws -> [LanguageProgress] { try await local.languageProgress() }
    public func weeklyMinutes() async throws -> [Int] { try await local.weeklyMinutes() }
    public func badges() async throws -> [Badge] { try await local.badges() }
    public func yearSummary() async throws -> YearSummary { try await local.yearSummary() }
    public func leaderboard() async throws -> [LeaderboardEntry] {
        guard api.isSignedIn else { return try await local.leaderboard() }
        do {
            return try await api.get("leaderboard", as: LeaderboardDTO.self).entries.map { LeaderboardEntry(rank: $0.rank, name: $0.name, xp: $0.xp, isMe: $0.isMe) }
        } catch DomainError.offline {
            return try await local.leaderboard()
        }
    }
}

/// Cấu hình app do trang quản trị đặt; lưu bản gần nhất để dùng khi mất mạng
public actor RemoteConfigService {
    let api: APIClient
    let defaults: UserDefaults
    public private(set) var current: RemoteConfigDTO

    public init(api: APIClient, defaults: UserDefaults = .standard) {
        self.api = api; self.defaults = defaults
        current = defaults.data(forKey: "tn.remoteConfig").flatMap { try? JSONDecoder().decode(RemoteConfigDTO.self, from: $0) } ?? .defaults
    }

    @discardableResult
    public func refresh() async -> RemoteConfigDTO {
        if let c = try? await api.get("config", as: RemoteConfigDTO.self) {
            current = c
            defaults.set(try? JSONEncoder().encode(c), forKey: "tn.remoteConfig")
        }
        return current
    }
}

/// Gửi giao dịch App Store lên máy chủ để gắn Premium vào tài khoản (POST /v1/me/purchases/apple)
public struct ApplePurchaseVerifier: Sendable {
    let api: APIClient
    let store: ProgressStore
    public init(api: APIClient, store: ProgressStore) { self.api = api; self.store = store }

    public func submit(signedTransaction: String) async throws {
        guard api.isSignedIn else { return }
        let user: AccountDTO = try await api.post("me/purchases/apple", body: AppleBody(signedTransaction: signedTransaction))
        try await store.update { user.apply(to: &$0) }
    }
}
