import Foundation
import Domain

public struct UserDefaultsPreferencesRepository: PreferencesRepository, @unchecked Sendable {
    private let defaults: UserDefaults
    private enum Key {
        static let learning = "learningPreferences"
        static let onboarded = "didOnboard"
    }

    public init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    public func learningPreferences() -> LearningPreferences {
        guard let data = defaults.data(forKey: Key.learning),
              let value = try? JSONDecoder().decode(LearningPreferences.self, from: data) else { return .default }
        return value
    }

    public func saveLearningPreferences(_ preferences: LearningPreferences) {
        defaults.set(try? JSONEncoder().encode(preferences), forKey: Key.learning)
    }

    public var hasOnboarded: Bool { defaults.bool(forKey: Key.onboarded) }
    public func setOnboarded(_ value: Bool) { defaults.set(value, forKey: Key.onboarded) }
}
