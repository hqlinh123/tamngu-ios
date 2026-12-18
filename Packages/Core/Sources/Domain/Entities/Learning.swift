import Foundation

// MARK: - Bài học & bài tập

public struct Lesson: Identifiable, Hashable, Codable, Sendable {
    public enum State: String, Codable, Sendable { case done, current, locked, reward }
    public let id: String
    public var unit: Int
    public var unitTitle: String
    public var title: String
    public var index: Int
    public var total: Int
    public var minutes: Int
    public var language: Language
    public var state: State
    public init(id: String, unit: Int, unitTitle: String, title: String, index: Int, total: Int, minutes: Int, language: Language, state: State) {
        self.id = id; self.unit = unit; self.unitTitle = unitTitle; self.title = title; self.index = index; self.total = total
        self.minutes = minutes; self.language = language; self.state = state
    }
}

public enum ExerciseKind: String, Codable, Sendable, CaseIterable {
    case multipleChoice, writing, dictation, sentenceBuild, fillBlank, shadowing, speaking
}

public struct LessonResult: Hashable, Sendable {
    public var xp: Int; public var accuracy: Double; public var newWords: Int; public var streak: Int
    public init(xp: Int, accuracy: Double, newWords: Int, streak: Int) { self.xp = xp; self.accuracy = accuracy; self.newWords = newWords; self.streak = streak }
}
