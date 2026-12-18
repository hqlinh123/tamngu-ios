import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class ExamPrepViewModel {
    public enum Exam: String, CaseIterable { case ielts = "IELTS", jlpt = "JLPT", hsk = "HSK" }
    public var exam: Exam = .ielts
}
