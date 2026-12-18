import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class LanguagePickViewModel {
    public var selected: Set<Language>
    public var level: Proficiency

    private let preferences: LearningPreferencesUseCase
    public init(preferences: LearningPreferencesUseCase) {
        self.preferences = preferences
        let saved = preferences.load()
        selected = saved.languages.isEmpty ? [.english, .japanese] : Set(saved.languages)
        level = saved.level
    }

    public func toggle(_ language: Language) {
        if selected.contains(language) { selected.remove(language) } else { selected.insert(language) }
    }

    public func savePreferences() {
        preferences.save(LearningPreferences(languages: Language.allCases.filter(selected.contains), level: level))
    }
}
