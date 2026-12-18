import Foundation

/// Lựa chọn khi bắt đầu: học ngôn ngữ nào, trình độ hiện tại
public struct LearningPreferences: Codable, Hashable, Sendable {
    public var languages: [Language]
    public var level: Proficiency
    public static let `default` = LearningPreferences(languages: [], level: .elementary)
    public init(languages: [Language], level: Proficiency) { self.languages = languages; self.level = level }
}
