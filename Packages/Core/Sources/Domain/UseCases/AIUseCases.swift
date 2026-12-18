import Foundation

/// Gói Free có giới hạn lượt AI mỗi ngày; Premium không giới hạn
public struct CheckAIQuotaUseCase: Sendable {
    public let ai: AIRepository
    public let purchases: PurchaseService
    /// nil = không giới hạn
    public func remaining() async -> Int? {
        if await purchases.hasActivePremium() { return nil }
        return try? await ai.remainingFreeTurns()
    }

    /// Chỉ chặn khi máy chủ nói rõ đã hết lượt (remaining == 0). Không hỏi được máy chủ (mất mạng, máy chủ lỗi)
    /// thì vẫn gửi — máy chủ tự kiểm tra lượt lần nữa và trả lỗi đúng nếu cần.
    public func ensureAvailable() async throws {
        if await purchases.hasActivePremium() { return }
        let left: Int?
        do { left = try await ai.remainingFreeTurns() }
        catch DomainError.signInRequired { throw DomainError.signInRequired }
        catch { return }
        if let left, left <= 0 { throw DomainError.aiLimitReached }
    }
    public init(ai: AIRepository, purchases: PurchaseService) { self.ai = ai; self.purchases = purchases }
}

public struct SendRoleplayMessageUseCase: Sendable {
    public let ai: AIRepository
    public let quota: CheckAIQuotaUseCase
    public func execute(history: [ChatMessage], language: Language, scenario: String? = nil) async throws -> [ChatMessage] {
        try await quota.ensureAvailable()
        return try await ai.roleplayReply(history: history, language: language, scenario: scenario)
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

/// Chấm phát âm ngay trên máy: so câu nhận dạng được (Speech framework) với câu mẫu
public struct ScorePronunciationUseCase: Sendable {
    public func execute(expected: String, heard: String, language: Language, seconds: Double? = nil) -> PronunciationScore {
        PronunciationGrader.score(expected: expected, heard: heard, language: language, seconds: seconds)
    }
    public init() {}
}

public enum PronunciationGrader {
    /// Đơn vị so khớp: từ (tiếng Anh) hoặc chữ (tiếng Nhật, Trung)
    static func units(_ text: String, _ language: Language) -> [String] {
        let n = ExerciseGrader.normalize(text, language)
        return language == .english ? n.split(separator: " ").map(String.init) : n.filter { !$0.isWhitespace }.map(String.init)
    }

    public static func score(expected: String, heard: String, language: Language, seconds: Double? = nil) -> PronunciationScore {
        let want = units(expected, language), got = units(heard, language)
        guard !want.isEmpty, !got.isEmpty else {
            return PronunciationScore(overall: 0, accuracy: 0, fluency: 0, intonation: 0, weakWord: nil, tip: "Chưa nghe được giọng bạn. Nói to, rõ và gần micro hơn nhé.")
        }
        var remaining = got
        var missed: [String] = []
        for w in want {
            if let i = remaining.firstIndex(of: w) { remaining.remove(at: i) } else { missed.append(w) }
        }
        let accuracy = Int((Double(want.count - missed.count) / Double(want.count) * 100).rounded())
        let similarity = Int((ExerciseGrader.similarity(heard, expected, language: language) * 100).rounded())
        // Độ trôi chảy: tốc độ nói so với khoảng tự nhiên (2–3,5 từ/giây; chữ Nhật/Trung gấp đôi)
        var fluency = similarity
        if let seconds, seconds > 0.3 {
            let rate = Double(got.count) / seconds, (lo, hi) = language == .english ? (2.0, 3.5) : (4.0, 7.0)
            let off = rate < lo ? (lo - rate) / lo : rate > hi ? (rate - hi) / hi : 0
            fluency = max(0, Int((100 - off * 100).rounded()))
        }
        let overall = Int((Double(accuracy) * 0.5 + Double(similarity) * 0.3 + Double(fluency) * 0.2).rounded())
        let weak = missed.first
        let tip: String
        switch overall {
        case 90...: tip = "Rất tốt! Thử nói nhanh và tự nhiên hơn một chút."
        case 70..<90: tip = weak.map { "Từ “\($0)” chưa rõ — nghe mẫu chậm rồi nói lại từ đó." } ?? "Khá tốt, giữ nhịp đều hơn nhé."
        default: tip = "Nghe câu mẫu chậm, nói từng cụm ngắn rồi ghép lại cả câu."
        }
        return PronunciationScore(overall: overall, accuracy: accuracy, fluency: fluency, intonation: similarity, weakWord: weak, tip: tip)
    }
}
