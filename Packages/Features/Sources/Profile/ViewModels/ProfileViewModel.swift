import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class ProfileViewModel {
    public private(set) var user: UserProfile = .placeholder
    public private(set) var state: ViewState = .idle

    private let getProfile: GetProfileUseCase
    public init(getProfile: GetProfileUseCase) { self.getProfile = getProfile }

    public func load() async {
        state = .loading
        do { user = try await getProfile.execute(); state = .loaded }
        catch { state = .failed(ErrorMessage.from(error)) }
    }
}
