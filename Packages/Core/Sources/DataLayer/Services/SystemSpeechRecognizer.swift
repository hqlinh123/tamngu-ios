#if os(iOS)
import Foundation
import AVFoundation
import Speech
import Domain

/// Nhận dạng giọng nói bằng framework Speech của Apple. Ưu tiên nhận dạng ngay trên máy (không gửi âm thanh lên mạng).
public final class SystemSpeechRecognizer: SpeechRecognitionService, @unchecked Sendable {
    private let engine = AVAudioEngine()
    private let lock = NSLock()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var latest = ""

    public init() {}

    public func requestAuthorization() async -> Bool {
        let speech = await withCheckedContinuation { (c: CheckedContinuation<Bool, Never>) in
            SFSpeechRecognizer.requestAuthorization { c.resume(returning: $0 == .authorized) }
        }
        guard speech else { return false }
        return await AVAudioApplication.requestRecordPermission()
    }

    public func start(language: Language, onPartial: @escaping @Sendable (String) -> Void) async throws {
        guard SFSpeechRecognizer.authorizationStatus() == .authorized else { throw SpeechRecognitionError.notAuthorized }
        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: language.speechLocale)), recognizer.isAvailable else {
            throw SpeechRecognitionError.unavailable
        }
        _ = await stop()

        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
        try session.setActive(true, options: .notifyOthersOnDeactivation)

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        if recognizer.supportsOnDeviceRecognition { request.requiresOnDeviceRecognition = true }

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in request.append(buffer) }

        lock.withLock { latest = ""; self.request = request }
        let task = recognizer.recognitionTask(with: request) { [weak self] result, _ in
            guard let self, let result else { return }
            let text = result.bestTranscription.formattedString
            self.lock.withLock { self.latest = text }
            onPartial(text)
        }
        lock.withLock { self.task = task }
        engine.prepare()
        try engine.start()
    }

    public func stop() async -> String {
        if engine.isRunning {
            engine.stop()
            engine.inputNode.removeTap(onBus: 0)
        }
        let (request, task) = lock.withLock { (self.request, self.task) }
        request?.endAudio()
        // Chờ một chút để nhận kết quả cuối
        if task != nil { try? await Task.sleep(for: .milliseconds(400)) }
        task?.finish()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        return lock.withLock {
            self.request = nil; self.task = nil
            return latest
        }
    }
}
#endif
