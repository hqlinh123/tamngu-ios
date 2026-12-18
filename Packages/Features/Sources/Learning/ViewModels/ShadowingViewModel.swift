import Foundation
import Observation
import PresentationKit

/// Nói theo người bản xứ: tô sáng từng từ theo nhịp đọc (karaoke)
@MainActor @Observable
public final class ShadowingViewModel {
    public let words = ["Could", "I", "check", "in", "a", "little", "early?"]
    public private(set) var currentWord = 3

    public func startKaraoke() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(600))
            currentWord = (currentWord + 1) % (words.count + 1)
        }
    }
}
