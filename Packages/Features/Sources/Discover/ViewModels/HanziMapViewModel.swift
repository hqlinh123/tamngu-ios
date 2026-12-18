import Foundation
import Observation
import PresentationKit

/// Bản đồ Hán tự: một chữ Hán, âm Hán Việt, cách đọc và các từ ghép trong kho từ (tiếng Nhật – Trung)
@MainActor @Observable
public final class HanziMapViewModel {
    public private(set) var all: [HanziInfo] = []
    public private(set) var current: HanziInfo?
    public var query = ""
    public private(set) var state: ViewState = .idle

    private let getHanzi: GetHanziUseCase
    private let speakText: SpeakTextUseCase
    public init(getHanzi: GetHanziUseCase, speak: SpeakTextUseCase) { self.getHanzi = getHanzi; self.speakText = speak }

    public func load() async {
        state = .loading
        do {
            all = try await getHanzi.execute()
            current = all.first
            state = all.isEmpty ? .empty : .loaded
        } catch { state = .failed(ErrorMessage.from(error)) }
    }

    /// Chữ để chọn nhanh
    public var picks: [HanziInfo] { Array(all.prefix(16)) }

    public func select(_ c: HanziInfo) { current = c }

    /// Tìm theo chữ, âm Hán Việt hoặc nghĩa
    public func search() {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return }
        current = all.first { $0.character == q || $0.hanViet?.lowercased() == q || $0.meaning?.lowercased() == q } ?? current
    }

    public func speak(_ word: Word, _ language: Language) async {
        await speakText.execute(word.surface(in: language), language: language, rate: 0.8)
    }
}
