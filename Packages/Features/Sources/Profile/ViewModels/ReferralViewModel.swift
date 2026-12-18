import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class ReferralViewModel {
    public private(set) var code = ""
    public private(set) var copied = false
    public var shareURL: URL { URL(string: "https://tamngu.vn/r/\(code)")! }

    private let getProfile: GetProfileUseCase
    public init(getProfile: GetProfileUseCase) { self.getProfile = getProfile }

    public func load() async { code = (try? await getProfile.execute().referralCode) ?? code }
    public func markCopied() { copied = true }
}
