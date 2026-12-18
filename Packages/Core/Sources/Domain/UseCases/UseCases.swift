import Foundation

/// Gom mọi UseCase của app, dựng từ các Repository/Service được tiêm vào.
/// App tạo một bản với repository thật; Preview và test dùng bản dữ liệu mẫu.
/// Mỗi module tính năng thêm hàm `make…ViewModel()` bằng extension của struct này.
public struct UseCases: Sendable {
    public let auth: AuthRepository
    public let user: UserRepository
    public let learning: LearningRepository
    public let vocabulary: VocabularyRepository
    public let content: ContentRepository
    public let ai: AIRepository
    public let tutors: TutorRepository
    public let billing: BillingRepository
    public let preferences: PreferencesRepository
    public let purchases: PurchaseService
    public let reminders: ReminderScheduler
    public let reminderData: ReminderRepository
    public let speech: SpeechService
    public let recognizer: SpeechRecognitionService
    public let handwriting: HandwritingRecognitionService

    public init(auth: AuthRepository, user: UserRepository, learning: LearningRepository, vocabulary: VocabularyRepository,
                content: ContentRepository, ai: AIRepository, tutors: TutorRepository, billing: BillingRepository,
                preferences: PreferencesRepository, purchases: PurchaseService, reminders: ReminderScheduler, speech: SpeechService,
                recognizer: SpeechRecognitionService, handwriting: HandwritingRecognitionService = NoHandwritingRecognizer(),
                reminderData: ReminderRepository = InMemoryReminderRepository()) {
        self.auth = auth; self.user = user; self.learning = learning; self.vocabulary = vocabulary
        self.content = content; self.ai = ai; self.tutors = tutors; self.billing = billing
        self.preferences = preferences; self.purchases = purchases; self.reminders = reminders; self.speech = speech
        self.recognizer = recognizer; self.handwriting = handwriting; self.reminderData = reminderData
    }

    public var recognizeHandwriting: RecognizeHandwritingUseCase { .init(recognizer: handwriting) }

    // Tài khoản
    public var signIn: SignInUseCase { .init(auth: auth) }
    public var signUp: SignUpUseCase { .init(auth: auth) }
    public var sendResetCode: SendResetCodeUseCase { .init(auth: auth) }
    public var resetPassword: ResetPasswordUseCase { .init(auth: auth) }
    public var signOut: SignOutUseCase { .init(auth: auth) }

    // Người dùng
    public var getProfile: GetProfileUseCase { .init(user: user) }
    public var getYearSummary: GetYearSummaryUseCase { .init(user: user) }
    public var getLearningStats: GetLearningStatsUseCase { .init(user: user) }
    public var getBadges: GetBadgesUseCase { .init(user: user) }
    public var getLeaderboard: GetLeaderboardUseCase { .init(user: user) }
    public var learningPreferences: LearningPreferencesUseCase { .init(preferences: preferences) }

    // Học
    public var getHomeDashboard: GetHomeDashboardUseCase { .init(user: user, learning: learning, vocabulary: vocabulary) }
    public var getCourseMap: GetCourseMapUseCase { .init(learning: learning) }
    public var completeLesson: CompleteLessonUseCase { .init(learning: learning) }
    public var startLesson: StartLessonUseCase { .init(learning: learning) }
    public var finishLesson: FinishLessonUseCase { .init(learning: learning) }
    public var speakText: SpeakTextUseCase { .init(speech: speech) }
    public var recognizeSpeech: RecognizeSpeechUseCase { .init(recognizer: recognizer) }
    public var updateReminders: UpdateRemindersUseCase { .init(scheduler: reminders, repository: reminderData) }

    // Từ vựng
    public var getVocabularyOverview: GetVocabularyOverviewUseCase { .init(vocabulary: vocabulary) }
    public var getWordDetail: GetWordDetailUseCase { .init(vocabulary: vocabulary) }
    public var searchWords: SearchWordsUseCase { .init(vocabulary: vocabulary) }
    public var saveWord: SaveWordUseCase { .init(vocabulary: vocabulary) }
    public var getAutoDecks: GetAutoDecksUseCase { .init(vocabulary: vocabulary) }
    public var generateDeck: GenerateDeckUseCase { .init(vocabulary: vocabulary) }
    public var getDueCards: GetDueCardsUseCase { .init(vocabulary: vocabulary) }
    public var reviewCard: ReviewCardUseCase { .init(vocabulary: vocabulary) }

    // Nội dung
    public var getArticles: GetArticlesUseCase { .init(content: content) }
    public var getArticle: GetArticleUseCase { .init(content: content) }
    public var getGames: GetGamesUseCase { .init(content: content) }
    public var getGameWords: GetGameWordsUseCase { .init(content: content) }
    public var getHanzi: GetHanziUseCase { .init(content: content) }
    public var getPremiumCatalog: GetPremiumCatalogUseCase { .init(billing: billing) }
    public var getOfflineInfo: GetOfflineInfoUseCase { .init(content: content) }
    public var placementTest: PlacementTestUseCase { .init(learning: learning, user: user) }
    public var getDailyGames: GetDailyGamesUseCase { .init(content: content) }

    // AI
    public var checkAIQuota: CheckAIQuotaUseCase { .init(ai: ai, purchases: purchases) }
    public var sendRoleplayMessage: SendRoleplayMessageUseCase { .init(ai: ai, quota: checkAIQuota) }
    public var askAITutor: AskAITutorUseCase { .init(ai: ai, quota: checkAIQuota) }
    public var scorePronunciation: ScorePronunciationUseCase { .init() }

    // Thanh toán
    public var getPremiumPlans: GetPremiumPlansUseCase { .init(purchases: purchases) }
    public var purchasePremium: PurchasePremiumUseCase { .init(purchases: purchases) }
    public var getPaymentHistory: GetPaymentHistoryUseCase { .init(billing: billing) }
    public var getTutors: GetTutorsUseCase { .init(tutors: tutors) }
    public var getTutorSlots: GetTutorSlotsUseCase { .init(tutors: tutors) }
    public var bookTutorSession: BookTutorSessionUseCase { .init(tutors: tutors) }
}
