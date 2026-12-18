import Foundation
import Observation
import PresentationKit

/// "Năm của bạn": tổng kết số liệu học trong năm từ tiến độ thật
@MainActor @Observable
public final class WrappedViewModel {
    public private(set) var summary: YearSummary?
    private let getSummary: GetYearSummaryUseCase
    public init(getSummary: GetYearSummaryUseCase) { self.getSummary = getSummary }
    public func load() async { summary = try? await getSummary.execute() }

    public var hours: String {
        guard let m = summary?.minutes else { return "0" }
        return m < 60 ? "\(m) phút" : String(format: "%.1f giờ", Double(m) / 60).replacingOccurrences(of: ".", with: ",")
    }

    public var shareText: String {
        guard let s = summary else { return "Mình đang học ngoại ngữ với Tam Ngữ! tamngu.vn" }
        return "Năm \(s.year) mình học \(s.wordsLearned) từ, \(s.lessons) bài trong \(s.activeDays) ngày với Tam Ngữ! tamngu.vn"
    }
}
