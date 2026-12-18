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
        // Cổng thanh toán (MoMo / ZaloPay / VNPay) quay về app sau khi trả tiền buổi học 1-1
        case "payment-result": router.push(.myPlan)
        default: break
        }
    }
}
