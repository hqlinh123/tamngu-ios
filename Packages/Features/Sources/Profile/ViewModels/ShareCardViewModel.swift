import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class ShareCardViewModel {
    public enum Template: String, CaseIterable { case streak = "Chuỗi ngày", badge = "Huy hiệu", year = "Năm 2026" }
    public var template: Template = .streak
}
