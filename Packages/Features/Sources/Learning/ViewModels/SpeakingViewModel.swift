import Foundation
import Observation
import PresentationKit

/// Luyện phát âm: ghi âm câu mẫu rồi gửi AI chấm điểm
@MainActor @Observable
public final class SpeakingViewModel {
    public let sentence = "Could I check in a little early?"
    public private(set) var recording = false
    public private(set) var score = PronunciationScore(overall: 86, accuracy: 88, fluency: 84, intonation: 79, weakWord: "early",
                                                tip: "Âm /ɝː/ cần kéo dài hơn, cong nhẹ đầu lưỡi về sau.")
    public private(set) var state: ViewState = .idle

    private let scorePronunciation: ScorePronunciationUseCase
    private let speak: SpeakTextUseCase
    public init(scorePronunciation: ScorePronunciationUseCase, speak: SpeakTextUseCase) {
        self.scorePronunciation = scorePronunciation; self.speak = speak
    }

    public func toggleRecording() async {
        recording.toggle()
        guard !recording else { return }
        // TODO: ghi âm bằng AVAudioRecorder, truyền URL file thật
        let file = FileManager.default.temporaryDirectory.appending(path: "speaking.m4a")
        state = .loading
        do {
            score = try await scorePronunciation.execute(audioURL: file, expected: sentence)
            state = .loaded
        } catch {
            state = .failed(ErrorMessage.from(error))
        }
    }

    public func playSlow(_ text: String) async { await speak.execute(text, language: .english, rate: 0.6) }
}
