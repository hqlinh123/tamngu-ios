import SwiftUI
import PresentationKit

/// Màn học: hiển thị lần lượt các câu hỏi của bài, chấm ngay, cuối bài hiện kết quả
public struct LessonView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: LessonViewModel
    @FocusState private var typing: Bool
    public init(viewModel: LessonViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        Group {
            switch viewModel.phase {
            case .loading:
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            case .failed(let message):
                TNEmptyState(.alert, tone: .warning, title: "Không mở được bài học", message: message) {
                    Button("Quay lại") { router.pop() }.buttonStyle(.tnPrimary)
                }
            case .finished:
                if let result = viewModel.result {
                    LessonCompleteView(viewModel: LessonCompleteViewModel(result: result, title: lessonTitle))
                }
            case .answering, .checked:
                if let e = viewModel.exercise { question(e) }
            }
        }
        .tnScreen()
        .navigationBarBackButtonHidden()
        .task { await viewModel.load() }
        .sensoryFeedback(trigger: viewModel.phase) { _, new in
            if case .checked(let ok) = new { return ok ? .success : .error }
            return nil
        }
    }

    private var lessonTitle: String {
        guard let l = viewModel.session?.lesson else { return "" }
        return "\(l.unitTitle) · Bài \(l.index)"
    }

    // MARK: Câu hỏi

    @ViewBuilder
    private func question(_ e: Exercise) -> some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ExerciseProgressHeader(value: viewModel.progress, label: "\(viewModel.index + 1)/\(viewModel.total)",
                                           color: e.language.tone.solid) { router.pop() }
                    VStack(alignment: .leading, spacing: 10) {
                        TNTag("\(e.language.vietnameseName) · \(viewModel.session?.lesson.unitTitle ?? "")", tone: e.language.tone)
                        Text(Self.instruction(e.kind)).font(TNFont.ui(22, .bold)).fixedSize(horizontal: false, vertical: true)
                    }
                    prompt(e)
                    answerArea(e)
                }
                .padding(.horizontal, 24).padding(.top, 12).padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            bottomBar(e)
        }
        .animation(.snappy, value: viewModel.isChecked)
        .id(e.id)
    }

    static func instruction(_ kind: Exercise.Kind) -> String {
        switch kind {
        case .chooseMeaning: "Từ này có nghĩa là gì?"
        case .chooseWord: "Chọn từ có nghĩa sau"
        case .listenChoose: "Nghe và chọn từ đúng"
        case .sentenceBuild: "Sắp xếp thành câu"
        case .fillBlank: "Điền vào chỗ trống"
        case .dictation: "Nghe và gõ lại câu"
        case .speaking: "Đọc to câu sau"
        }
    }

    @ViewBuilder
    private func prompt(_ e: Exercise) -> some View {
        switch e.kind {
        case .chooseMeaning, .speaking:
            VStack(spacing: 10) {
                Text(e.prompt).font(TNFont.script(e.language.script, e.kind == .speaking ? 26 : 52))
                    .multilineTextAlignment(.center).minimumScaleFactor(0.5)
                if let r = e.promptReading { Text(r).font(TNFont.ui(15)).foregroundStyle(TNColor.ink3).multilineTextAlignment(.center) }
                if let h = e.hint { Text(h).font(TNFont.ui(14)).foregroundStyle(TNColor.ink2).multilineTextAlignment(.center) }
                listenButton(e)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 24).padding(.horizontal, 16)
            .background(TNColor.surface, in: RoundedRectangle(cornerRadius: TNRadius.hero, style: .continuous))
        case .chooseWord, .sentenceBuild:
            Text(e.prompt).font(TNFont.ui(20, .semibold)).frame(maxWidth: .infinity, alignment: .leading)
                .padding(18).background(TNColor.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        case .fillBlank:
            VStack(alignment: .leading, spacing: 8) {
                Text(e.prompt).font(TNFont.script(e.language.script, 24))
                if let h = e.hint { Text(h).font(TNFont.ui(14)).foregroundStyle(TNColor.ink3) }
            }
            .frame(maxWidth: .infinity, alignment: .leading).padding(18)
            .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        case .listenChoose, .dictation:
            HStack(spacing: 16) {
                Spacer()
                Button { Task { await viewModel.play() } } label: {
                    Image(.speaker).font(.system(size: 34, weight: .semibold)).foregroundStyle(.white)
                        .frame(width: 96, height: 96).background(e.language.tone.solid, in: Circle())
                }
                .buttonStyle(.plain).accessibilityLabel("Nghe")
                Button { Task { await viewModel.play(slow: true) } } label: {
                    Text("0.6×").font(TNFont.ui(15, .bold)).foregroundStyle(e.language.tone.ink)
                        .frame(width: 60, height: 60).background(e.language.tone.tint, in: Circle())
                }
                .buttonStyle(.plain).accessibilityLabel("Nghe chậm")
                Spacer()
            }
            .padding(.vertical, 16)
            .task { await viewModel.play() }
        }
    }

    private func listenButton(_ e: Exercise) -> some View {
        Button { Task { await viewModel.play() } } label: {
            TNIconLabel("Nghe", icon: .speaker).font(TNFont.ui(14, .semibold)).foregroundStyle(e.language.tone.ink)
                .padding(.horizontal, 16).frame(height: 44).background(TNColor.background, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: Trả lời

    @ViewBuilder
    private func answerArea(_ e: Exercise) -> some View {
        switch e.kind {
        case .chooseMeaning, .chooseWord, .listenChoose, .fillBlank:
            let wide = e.options.contains { $0.count > 14 }
            LazyVGrid(columns: wide ? [GridItem(.flexible())] : [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
                ForEach(e.options, id: \.self) { o in
                    OptionButton(title: o, state: optionState(o, e)) { viewModel.select(o) }
                }
            }
        case .sentenceBuild:
            VStack(spacing: 18) {
                TNFlowLayout(spacing: 8) {
                    ForEach(viewModel.built, id: \.self) { i in WordTile(text: e.options[i], used: false) { viewModel.removeToken(i) } }
                }
                .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading).padding(12)
                .overlay(alignment: .bottom) { Rectangle().fill(TNColor.lineStrong).frame(height: 2) }
                TNFlowLayout(spacing: 8, alignment: .center) {
                    ForEach(e.options.indices, id: \.self) { i in
                        WordTile(text: e.options[i], used: viewModel.built.contains(i)) { viewModel.tapToken(i) }
                    }
                }
            }
        case .dictation:
            TextField("Gõ câu bạn nghe được…", text: $viewModel.typed, axis: .vertical)
                .font(TNFont.ui(18)).lineLimit(3...5).focused($typing)
                .textInputAutocapitalization(.sentences).autocorrectionDisabled()
                .padding(16).background(TNColor.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(TNColor.line, lineWidth: 2))
                .disabled(viewModel.isChecked)
                .onAppear { typing = true }
        case .speaking:
            VStack(spacing: 14) {
                Button { Task { await viewModel.toggleListening() } } label: {
                    Image(viewModel.listening ? TNIcon.pause : TNIcon.mic).font(.system(size: 30, weight: .semibold)).foregroundStyle(.white)
                        .frame(width: 88, height: 88)
                        .background(viewModel.listening ? TNColor.ja : e.language.tone.solid, in: Circle())
                }
                .buttonStyle(.plain).disabled(viewModel.isChecked)
                .accessibilityLabel(viewModel.listening ? "Dừng ghi âm" : "Bắt đầu nói")
                Text(viewModel.listening ? "Đang nghe… bấm để dừng" : (viewModel.transcript.isEmpty ? "Bấm micro rồi đọc câu trên" : "Bạn đã nói:"))
                    .font(TNFont.ui(14)).foregroundStyle(TNColor.ink3)
                if !viewModel.transcript.isEmpty {
                    Text(viewModel.transcript).font(TNFont.script(e.language.script, 18, .regular)).multilineTextAlignment(.center)
                }
                if viewModel.micDenied {
                    Text("Cần quyền micro và nhận dạng giọng nói. Bật trong Cài đặt › Tam Ngữ, hoặc bấm Bỏ qua.")
                        .font(TNFont.ui(13)).foregroundStyle(TNColor.jaInk).multilineTextAlignment(.center)
                } else if viewModel.heardNothing {
                    Text("Chưa nghe được gì. Nói to, rõ và gần micro rồi thử lại, hoặc bấm Bỏ qua. Trên Simulator: bật micro của Mac trong menu I/O ▸ Audio Input của Simulator.")
                        .font(TNFont.ui(13)).foregroundStyle(TNColor.jaInk).multilineTextAlignment(.center)
                } else if let e = viewModel.micError {
                    Text(e + " Hoặc bấm Bỏ qua.").font(TNFont.ui(13)).foregroundStyle(TNColor.jaInk).multilineTextAlignment(.center)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func optionState(_ o: String, _ e: Exercise) -> OptionButton.State {
        guard viewModel.isChecked else { return o == viewModel.selected ? .selected : .idle }
        if o == e.answer { return .correct }
        return o == viewModel.selected ? .wrong : .dim
    }

    // MARK: Thanh dưới

    @ViewBuilder
    private func bottomBar(_ e: Exercise) -> some View {
        if viewModel.isChecked {
            FeedbackSheet(correct: viewModel.lastCorrect,
                          answer: viewModel.lastCorrect ? nil : viewModel.correctAnswerText,
                          detail: viewModel.feedbackDetail,
                          xpText: viewModel.lastCorrect ? "+1 XP" : nil) {
                Task { await viewModel.next() }
            }
        } else {
            HStack(spacing: 10) {
                if e.kind == .speaking || e.kind == .listenChoose || e.kind == .dictation {
                    Button("Bỏ qua") { viewModel.skip() }.buttonStyle(TNOutlineButtonStyle(height: 54)).frame(width: 110)
                }
                Button(e.kind == .speaking && viewModel.listening ? "Dừng & kiểm tra" : "Kiểm tra") { typing = false; Task { await viewModel.submit() } }
                    .buttonStyle(.tnAccent(e.language.tone.solid)).disabled(!viewModel.canCheck)
                    .opacity(viewModel.canCheck ? 1 : 0.5)
            }
            .padding(.horizontal, 24).padding(.vertical, 12)
        }
    }
}

#Preview {
    NavigationStack { LessonView(viewModel: UseCases.preview.makeLessonViewModel(lessonID: nil)) }
        .environment(Router())
}
