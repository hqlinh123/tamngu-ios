import Foundation
import Navigation

/// tamngu://lesson, tamngu://review … (dùng cho widget, thông báo, Siri)
enum DeepLink {
    @MainActor static func handle(_ url: URL, router: Router) {
        guard url.scheme == "tamngu" else { return }
        switch url.host() {
        case "lesson": router.push(.lesson)
        case "review": router.push(.review)
        case "speaking": router.push(.speaking)
        case "word": router.push(.wordDetail(id: url.lastPathComponent))
        default: break
        }
    }
}
