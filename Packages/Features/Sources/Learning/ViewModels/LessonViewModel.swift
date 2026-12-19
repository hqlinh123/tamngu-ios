import Foundation
import Observation
import PresentationKit

/// Một phiên học: lần lượt từng câu hỏi, chấm đúng/sai, cuối bài lưu kết quả (XP, phút học, chuỗi ngày, thẻ ôn tập)
@MainActor @Observable
public final class LessonViewModel {
    public enum Phase: Equatable {
        case loading
        case answering
        case checked(correct: Bool)
        case finished
        case failed(String)
    }

    /// nil = bài hiện tại trong lộ trình của ngôn ngữ đang học
    public let lessonID: String?
    public private(set) var phase: Phase = .loading
    public private(set) var session: LessonSession?
    public private(set) var index = 0
    public private(set) var correctCount = 0
    public private(set) var result: LessonResult?

    // Câu trả lời đang nhập
    public private(set) var selected: String?
    /// Vị trí các mảnh đã chọn (bài sắp xếp câu), theo thứ tự chọn
    public private(set) var built: [Int] = []
    public var typed = ""
    public private(set) var transcript = ""
    public private(set) var listening = false
    /// Đã ghi âm xong nhưng máy không nhận ra chữ nào
    public private(set) var heardNothing = false
    public private(set) var micDenied = false
    /// Lỗi khi bật micro (không có micro, nhận dạng chưa sẵn sàng…)
    public private(set) var micError: String?

    private var startedAt = Date()
    private let startLesson: StartLessonUseCase
    private let finishLesson: FinishLessonUseCase
    private let getCourseMap: GetCourseMapUseCase
    private let preferences: LearningPreferencesUseCase
    private let speakText: SpeakTextUseCase
    private let recognize: RecognizeSpeechUseCase

    public init(lessonID: String?, startLesson: StartLessonUseCase, finishLesson: FinishLessonUseCase,
                getCourseMap: GetCourseMapUseCase, preferences: LearningPreferencesUseCase,
                speak: SpeakTextUseCase, recognize: RecognizeSpeechUseCase) {
        self.lessonID = lessonID; self.startLesson = startLesson; self.finishLesson = finishLesson
        self.getCourseMap = getCourseMap; self.preferences = preferences; self.speakText = speak; self.recognize = recognize
    }

    // MARK: Trạng thái hiển thị

    public var exercise: Exercise? {
        guard let session, session.exercises.indices.contains(index) else { return nil }
        return session.exercises[index]
    }
    public var total: Int { session?.exercises.count ?? 0 }
    public var progress: Double { total == 0 ? 0 : Double(index) / Double(total) }
    public var language: Language { session?.lesson.language ?? .english }
    public var isChecked: Bool { if case .checked = phase { return true }; return false }
    public var lastCorrect: Bool { phase == .checked(correct: true) }

    /// Bài nói sai: những từ chính chưa nói đúng (để gợi ý người học)
    public var missedWords: [String] {
        guard let e = exercise, e.kind == .speaking, !transcript.isEmpty else { return [] }
        return ExerciseGrader.missedWords(e, response: transcript)
    }

    /// Dòng giải thích dưới kết quả
    public var feedbackDetail: String? {
        let hint = exercise?.hint
        guard !lastCorrect, !missedWords.isEmpty else { return hint }
        let missed = "Chưa nói đúng: " + missedWords.joined(separator: ", ")
        return [missed, hint].compactMap { $0 }.joined(separator: "\n")
    }

    /// Câu trả lời hiện tại dạng chuỗi để chấm
    public var response: String {
        guard let e = exercise else { return "" }
        switch e.kind {
        case .chooseMeaning, .chooseWord, .listenChoose, .fillBlank: return selected ?? ""
        case .sentenceBuild: return built.map { e.options[$0] }.joined(separator: Exercise.tokenSeparator)
        case .dictation: return typed
        case .speaking: return transcript
        }
    }

    public var canCheck: Bool {
        guard phase == .answering, let e = exercise else { return false }
        switch e.kind {
        case .sentenceBuild: return !built.isEmpty
        case .dictation: return !typed.trimmingCharacters(in: .whitespaces).isEmpty
        // Đang ghi âm cũng bấm được: "Kiểm tra" sẽ dừng ghi rồi chấm
        case .speaking: return listening || !transcript.isEmpty
        default: return selected != nil
        }
    }

    /// Đáp án đúng để hiện trong phần phản hồi
    public var correctAnswerText: String {
        guard let e = exercise else { return "" }
        if e.kind == .sentenceBuild { return e.answerTokens.joined(separator: e.language == .english ? " " : "") }
        return e.answer
    }

    // MARK: Hành động

    public func load() async {
        guard session == nil else { return }
        phase = .loading
        do {
            let id: String
            if let lessonID { id = lessonID } else {
                let language = preferences.load().languages.first ?? .english
                let map = try await getCourseMap.execute(language: language)
                guard let current = map.first(where: { $0.state == .current }) ?? map.last else { throw DomainError.notFound }
                id = current.id
            }
            session = try await startLesson.execute(lessonID: id)
            startedAt = .now
            phase = .answering
        } catch {
            phase = .failed(ErrorMessage.from(error))
        }
    }

    public func select(_ option: String) {
        guard phase == .answering else { return }
        selected = option
    }

    public func tapToken(_ position: Int) {
        guard phase == .answering, !built.contains(position) else { return }
        built.append(position)
    }

    public func removeToken(_ position: Int) {
        guard phase == .answering else { return }
        built.removeAll { $0 == position }
    }

    public func check() {
        guard canCheck, let e = exercise else { return }
        let ok = ExerciseGrader.isCorrect(e, response: response)
        if ok { correctCount += 1 }
        phase = .checked(correct: ok)
    }

    /// Nút "Kiểm tra": bài nói đang ghi âm thì dừng trước, không nghe được gì thì báo thay vì chấm sai
    public func submit() async {
        guard canCheck, let e = exercise else { return }
        if e.kind == .speaking {
            if listening { await toggleListening() }
            guard !transcript.isEmpty else { heardNothing = true; return }
        }
        check()
    }

    /// Bỏ qua bài nói (không có micro, đang ở nơi ồn…): tính là chưa đúng nhưng không chặn bài học
    public func skip() {
        guard phase == .answering else { return }
        Task { _ = await recognize.stop() }
        listening = false
        phase = .checked(correct: false)
    }

    public func next() async {
        guard isChecked else { return }
        selected = nil; built = []; typed = ""; transcript = ""; heardNothing = false
        if index + 1 < total {
            index += 1
            phase = .answering
            return
        }
        guard let session else { return }
        do {
            result = try await finishLesson.execute(session: session, correct: correctCount, startedAt: startedAt)
            phase = .finished
        } catch {
            phase = .failed(ErrorMessage.from(error))
        }
    }

    /// Đọc câu hỏi (bài nghe) hoặc từ đang hỏi
    public func play(slow: Bool = false) async {
        guard let e = exercise else { return }
        let text: String
        switch e.kind {
        case .chooseWord, .sentenceBuild, .fillBlank: text = e.answer.replacingOccurrences(of: Exercise.tokenSeparator, with: " ")
        default: text = e.prompt
        }
        await speakText.execute(text, language: e.language, rate: slow ? 0.6 : 0.9)
    }

    public func toggleListening() async {
        if listening {
            let text = await recognize.stop()
            if !text.isEmpty { transcript = text }
            listening = false
            heardNothing = transcript.isEmpty
            return
        }
        guard await recognize.requestAuthorization() else { micDenied = true; return }
        transcript = ""; micError = nil; heardNothing = false
        do {
            try await recognize.start(language: language) { [weak self] partial in
                Task { @MainActor in self?.transcript = partial }
            }
            listening = true
        } catch SpeechRecognitionError.notAuthorized {
            micDenied = true
        } catch {
            micError = ErrorMessage.from(error)
        }
    }
}
