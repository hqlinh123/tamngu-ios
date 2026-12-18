import Foundation
import Observation
import PresentationKit

/// Bài kiểm tra trình độ tự điều chỉnh độ khó: đúng → bộ từ khó hơn, sai → dễ hơn.
/// Câu hỏi sinh từ nội dung khoá học; kết quả đánh dấu các bộ đã biết để học tiếp từ đúng chỗ.
@MainActor @Observable
public final class PlacementTestViewModel {
    public static let questionCount = 10

    public private(set) var language: Language = .english
    public private(set) var levels: [PlacementLevel] = []
    /// Bậc đang hỏi (chỉ số bộ từ)
    public private(set) var estimate = 0
    public private(set) var question: Exercise?
    public private(set) var answered = 0
    public var choice: String?
    public private(set) var state: ViewState = .idle
    public private(set) var applied = false
    private var asked: Set<String> = []
    /// Bậc cao nhất đã trả lời đúng
    private var bestPassed = -1

    private let test: PlacementTestUseCase
    public init(test: PlacementTestUseCase) { self.test = test }

    public var finished: Bool { state == .loaded && (answered >= Self.questionCount || question == nil) }
    /// Bộ nên bắt đầu học (0-based)
    public var recommendedUnit: Int { min(max(0, bestPassed + 1), max(0, levels.count - 1)) }

    public func load() async {
        state = .loading
        do {
            language = await test.language()
            levels = try await test.levels(language: language)
            guard !levels.isEmpty else { state = .empty; return }
            estimate = 0; answered = 0; asked = []; bestPassed = -1; applied = false
            question = nextQuestion()
            state = .loaded
        } catch { state = .failed(ErrorMessage.from(error)) }
    }

    /// Câu chưa hỏi ở bậc hiện tại; hết thì lấy bậc gần nhất còn câu
    private func nextQuestion() -> Exercise? {
        let order = levels.indices.sorted { abs($0 - estimate) < abs($1 - estimate) }
        for i in order {
            if let q = levels[i].questions.first(where: { !asked.contains($0.id) }) { estimate = i; return q }
        }
        return nil
    }

    public func check() {
        guard let q = question else { return }
        let correct = choice.map { ExerciseGrader.isCorrect(q, response: $0) } ?? false
        asked.insert(q.id); answered += 1
        if correct { bestPassed = max(bestPassed, estimate); estimate = min(levels.count - 1, estimate + 1) }
        else { estimate = max(0, estimate - 1) }
        choice = nil
        question = answered < Self.questionCount ? nextQuestion() : nil
    }

    public func skip() { choice = nil; check() }

    public func apply() async {
        try? await test.apply(language: language, unitIndex: recommendedUnit)
        applied = true
    }
}
