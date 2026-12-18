import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class CourseMapViewModel {
    public var language: Language = .english
    public private(set) var lessons: [Lesson] = []
    public private(set) var state: ViewState = .idle

    private let getCourseMap: GetCourseMapUseCase
    public init(getCourseMap: GetCourseMapUseCase) { self.getCourseMap = getCourseMap }

    public func load() async {
        state = .loading
        do {
            lessons = try await getCourseMap.execute(language: language)
            state = lessons.isEmpty ? .empty : .loaded
        } catch {
            state = .failed(ErrorMessage.from(error))
        }
    }
}
