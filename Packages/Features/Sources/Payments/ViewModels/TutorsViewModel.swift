import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class TutorsViewModel {
    public var filter: Language?
    public private(set) var tutors: [Tutor] = []

    private let getTutors: GetTutorsUseCase
    public init(getTutors: GetTutorsUseCase) { self.getTutors = getTutors }

    public func load() async { tutors = (try? await getTutors.execute(language: filter)) ?? tutors }
}
