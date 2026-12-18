import Foundation

/// Gói Free có giới hạn lượt AI mỗi ngày; Premium không giới hạn
public struct CheckAIQuotaUseCase: Sendable {
    public let ai: AIRepository
    public let purchases: PurchaseService
    /// nil = không giới hạn
    public func remaining() async -> Int? {
        if await purchases.hasActivePremium() { return nil }
        return await ai.remainingFreeTurns()
    }
    public func ensureAvailable() async throws {
        if let left = await remaining(), left <= 0 { throw DomainError.aiLimitReached }
    }
    public init(ai: AIRepository, purchases: PurchaseService) { self.ai = ai; self.purchases = purchases }
}

public struct SendRoleplayMessageUseCase: Sendable {
    public let ai: AIRepository
    public let quota: CheckAIQuotaUseCase
    public func execute(history: [ChatMessage], language: Language) async throws -> [ChatMessage] {
        try await quota.ensureAvailable()
        return try await ai.roleplayReply(history: history, language: language)
    }
    public init(ai: AIRepository, quota: CheckAIQuotaUseCase) { self.ai = ai; self.quota = quota }
}

public struct AskAITutorUseCase: Sendable {
    public let ai: AIRepository
    public let quota: CheckAIQuotaUseCase
    public func execute(question: String, imageData: Data? = nil) async throws -> ChatMessage {
        let q = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty || imageData != nil else { throw DomainError.emptyField("Câu hỏi") }
        try await quota.ensureAvailable()
        return try await ai.tutorAnswer(question: q, imageData: imageData)
    }
    public init(ai: AIRepository, quota: CheckAIQuotaUseCase) { self.ai = ai; self.quota = quota }
}

public struct ScorePronunciationUseCase: Sendable {
    public let ai: AIRepository
    public func execute(audioURL: URL, expected: String) async throws -> PronunciationScore {
        try await ai.pronunciationScore(audioURL: audioURL, expected: expected)
    }
    public init(ai: AIRepository) { self.ai = ai }
}
