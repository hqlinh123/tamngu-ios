#if os(iOS)
import Foundation
import AVFoundation
import Speech
import Domain

/// Nhận dạng giọng nói bằng framework Speech của Apple. Ưu tiên nhận dạng ngay trên máy (không gửi âm thanh lên mạng).
public final class SystemSpeechRecognizer: SpeechRecognitionService, @unchecked Sendable {
    /// Tạo engine mới mỗi lần nghe: engine cũ giữ định dạng micro của phiên âm thanh trước
    /// (ví dụ sau khi app vừa đọc mẫu bằng giọng máy) → lệch tần số mẫu với phần cứng và crash khi gắn tap.
    private var engine: AVAudioEngine?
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
        try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker, .allowBluetooth])
        try session.setActive(true, options: .notifyOthersOnDeactivation)
        guard session.isInputAvailable else { throw SpeechRecognitionError.noMicrophone }

        let engine = AVAudioEngine()
        let input = engine.inputNode
        // Định dạng phần cứng thật của micro, đọc sau khi phiên âm thanh đã bật
        let format = input.inputFormat(forBus: 0)
        guard Self.isUsable(format) else {
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            throw SpeechRecognitionError.noMicrophone
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        // Ưu tiên nhận dạng trên máy (riêng tư, không cần mạng). Simulator thường báo hỗ trợ nhưng không ra kết quả → dùng nhận dạng của Apple.
        #if !targetEnvironment(simulator)
        if recognizer.supportsOnDeviceRecognition { request.requiresOnDeviceRecognition = true }
        #endif

        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in request.append(buffer) }

        lock.withLock { latest = ""; self.request = request }
        let task = recognizer.recognitionTask(with: request) { [weak self] result, error in
            #if DEBUG
            if let error { print("[Speech] lỗi nhận dạng: \(error.localizedDescription)") }
            #endif
            guard let self, let result else { return }
            let text = result.bestTranscription.formattedString
            self.lock.withLock { self.latest = text }
            onPartial(text)
        }
        lock.withLock { self.task = task; self.engine = engine }
        engine.prepare()
        do { try engine.start() } catch {
            input.removeTap(onBus: 0)
            _ = await stop()
            throw SpeechRecognitionError.noMicrophone
        }
    }

    /// Tần số mẫu và số kênh phải > 0 — nếu không, AVAudioEngine ném ngoại lệ Objective-C làm app crash
    static func isUsable(_ format: AVAudioFormat) -> Bool {
        format.sampleRate > 0 && format.channelCount > 0
    }

    public func stop() async -> String {
        let engine = lock.withLock { () -> AVAudioEngine? in let e = self.engine; self.engine = nil; return e }
        if let engine {
            if engine.isRunning { engine.stop() }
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
