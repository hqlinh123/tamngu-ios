import Foundation

/// Lưu cài đặt cục bộ trên máy
public protocol PreferencesRepository: Sendable {
    func learningPreferences() -> LearningPreferences
    func saveLearningPreferences(_ preferences: LearningPreferences)
    var hasOnboarded: Bool { get }
    func setOnboarded(_ value: Bool)
}
