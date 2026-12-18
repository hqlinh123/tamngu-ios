import Foundation
import Observation
import PresentationKit

/// Luyện thanh điệu tiếng Trung: nghe mẫu, đọc lại; máy nhận dạng giọng nói (zh-CN) —
/// nghe ra đúng chữ là đúng thanh, nghe thành chữ khác thì báo lại để sửa.
@MainActor @Observable
public final class ToneCoachViewModel {
    public enum Result: Equatable { case correct, wrong(heard: String), silent }

    public private(set) var words: [Word] = []
    public private(set) var index = 0
    public private(set) var listening = false
    public private(set) var heard = ""
    public private(set) var result: Result?
    public private(set) var state: ViewState = .idle
    public private(set) var permissionDenied = false
    public private(set) var micError: String?

    private let getWords: GetGameWordsUseCase
    private let speech: RecognizeSpeechUseCase
    private let speak: SpeakTextUseCase
    public init(words: GetGameWordsUseCase, speech: RecognizeSpeechUseCase, speak: SpeakTextUseCase) {
        self.getWords = words; self.speech = speech; self.speak = speak
    }

    public var word: Word? { words.indices.contains(index) ? words[index] : nil }
    public var tones: [Int] { ToneMarks.tones(word?.pinyin ?? "") }

    public func load() async {
        state = .loading
        do {
            words = try await getWords.execute(count: 30).filter { !ToneMarks.tones($0.pinyin ?? "").isEmpty }
            state = words.isEmpty ? .empty : .loaded
        } catch { state = .failed(ErrorMessage.from(error)) }
    }

    public func playModel(slow: Bool = false) async {
        guard let w = word else { return }
        await speak.execute(w.chinese, language: .chinese, rate: slow ? 0.5 : 0.8)
    }

    public func toggleListening() async {
        guard let w = word else { return }
        if listening {
            listening = false
            let text = await speech.stop()
            heard = text
            let hanzi = text.filter { $0.unicodeScalars.allSatisfy { (0x4E00...0x9FFF).contains($0.value) } }
            result = hanzi.isEmpty ? .silent : (hanzi.contains(w.chinese) ? .correct : .wrong(heard: hanzi))
            return
        }
        guard await speech.requestAuthorization() else { permissionDenied = true; return }
        result = nil; heard = ""; micError = nil
        do {
            try await speech.start(language: .chinese) { [weak self] partial in Task { @MainActor in self?.heard = partial } }
            listening = true
        } catch SpeechRecognitionError.notAuthorized {
            permissionDenied = true
        } catch { micError = ErrorMessage.from(error) }
    }

    public func next() {
        guard !words.isEmpty else { return }
        index = (index + 1) % words.count; result = nil; heard = ""
    }
}
