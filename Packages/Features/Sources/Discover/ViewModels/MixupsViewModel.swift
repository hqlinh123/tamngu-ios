import Foundation
import Observation
import PresentationKit

/// Sổ nhầm lẫn chéo: các cặp chữ Nhật – Trung người học đã chọn sai trong trò Cặp bẫy
@MainActor @Observable
public final class MixupsViewModel {
    public private(set) var entries: [MixupEntry] = []
    public private(set) var state: ViewState = .idle
    private let words: GetGameWordsUseCase
    public init(words: GetGameWordsUseCase) { self.words = words }

    public func load() async {
        state = .loading
        do { entries = try await words.mixups(); state = entries.isEmpty ? .empty : .loaded }
        catch { state = .failed(ErrorMessage.from(error)) }
    }

    public var totalMisses: Int { entries.reduce(0) { $0 + $1.misses } }
}
