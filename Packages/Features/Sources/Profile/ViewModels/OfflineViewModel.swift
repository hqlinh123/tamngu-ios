import Foundation
import Observation
import PresentationKit

/// Học offline: cài đặt tải bài về máy
@MainActor @Observable
public final class OfflineViewModel {
    public var wifiOnly = true
    public var autoNext = true
}
