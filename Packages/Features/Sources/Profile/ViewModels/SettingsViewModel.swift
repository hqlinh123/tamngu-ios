import Foundation
import Observation
import PresentationKit

/// Cài đặt hiển thị chữ, âm thanh, giao diện — lưu bằng LearningPreferences
@MainActor @Observable
public final class SettingsViewModel {
    public var simplified = true
    public var furigana = true
    public var romaji = false
    public var hanViet = true
    public var sfx = true
    public var speed = 0.8
    public var fontScale = 0.55
    public var theme = "Theo máy"
    public var confirmDelete = false

    private let signOutUseCase: SignOutUseCase
    public init(signOut: SignOutUseCase) { self.signOutUseCase = signOut }

    public func signOut() async { await signOutUseCase.execute() }
}
