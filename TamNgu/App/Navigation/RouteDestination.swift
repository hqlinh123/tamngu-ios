import SwiftUI
import PresentationKit
import Onboarding
import Auth
import Home
import Learning
import Vocabulary
import Reading
import Games
import Discover
import Profile
import Payments
import ProgressFeature
import SystemStates

/// Ánh xạ Route → màn hình, tạo ViewModel qua AppContainer.
/// Nơi duy nhất trong app biết tất cả màn hình.
struct RouteDestination: View {
    @Environment(AppContainer.self) private var container
    let route: Route

    var body: some View {
        switch route {
        // Bắt đầu & tài khoản
        case .welcome: WelcomeView()
        case .languagePick: LanguagePickView(viewModel: container.useCases.makeLanguagePickViewModel())
        case .placementTest: PlacementTestView(viewModel: container.useCases.makePlacementTestViewModel())
        case .login: LoginView(viewModel: container.useCases.makeLoginViewModel())
        case .signup: SignupView(viewModel: container.useCases.makeSignupViewModel())
        case .forgotPassword: ForgotPasswordView(viewModel: container.useCases.makeForgotPasswordViewModel())
        case .otpVerify(let email): OtpVerifyView(viewModel: container.useCases.makeOtpVerifyViewModel(email: email))
        // Học
        case .home: HomeView(viewModel: container.useCases.makeHomeViewModel())
        case .courseMap: CourseMapView(viewModel: container.useCases.makeCourseMapViewModel())
        case .lesson: LessonView(viewModel: container.useCases.makeLessonViewModel(lessonID: nil))
        case .lessonByID(let id): LessonView(viewModel: container.useCases.makeLessonViewModel(lessonID: id))
        case .writing: WritingView(viewModel: container.useCases.makeWritingViewModel())
        case .review: ReviewView(viewModel: container.useCases.makeReviewViewModel())
        // Luyện tập rời: sinh bài mới từ câu ví dụ trong nội dung, dùng chung giao diện bài học
        case .speaking, .shadowing: LessonView(viewModel: container.useCases.makeLessonViewModel(lessonID: "practice.auto.speaking"))
        case .dictation: LessonView(viewModel: container.useCases.makeLessonViewModel(lessonID: "practice.auto.dictation"))
        case .sentenceBuild: LessonView(viewModel: container.useCases.makeLessonViewModel(lessonID: "practice.auto.sentenceBuild"))
        case .fillBlank: LessonView(viewModel: container.useCases.makeLessonViewModel(lessonID: "practice.auto.fillBlank"))
        case .lessonComplete: LessonCompleteView(viewModel: container.useCases.makeLessonCompleteViewModel())
        case .progress: LearningProgressView(viewModel: container.useCases.makeProgressViewModel())
        case .reminders: RemindersView(viewModel: container.useCases.makeRemindersViewModel())
        case .lockScreenPreview: LockScreenPreviewView()
        // Từ vựng & đọc
        case .vocabulary: VocabularyView(viewModel: container.useCases.makeVocabularyViewModel())
        case .wordDetail(let id): WordDetailView(viewModel: container.useCases.makeWordDetailViewModel(id: id))
        case .searchResults(let q): SearchResultsView(viewModel: container.useCases.makeSearchResultsViewModel(query: q))
        case .autoDecks: AutoDecksView(viewModel: container.useCases.makeAutoDecksViewModel())
        case .emptyVocabulary: EmptyVocabularyView()
        case .articles: ArticlesView(viewModel: container.useCases.makeArticlesViewModel())
        case .reader(let id): ReaderView(viewModel: container.useCases.makeReaderViewModel(id: id))
        // Trò chơi
        case .games: GamesView()
        case .gameLibrary: GameLibraryView(viewModel: container.useCases.makeGameLibraryViewModel())
        case .dailyGames: DailyGamesView(viewModel: container.useCases.makeDailyGamesViewModel())
        case .matchGame: MatchGameView(viewModel: container.useCases.makeMatchGameViewModel())
        case .connectGame: ConnectGameView(viewModel: container.useCases.makeConnectGameViewModel())
        case .trapGame: TrapGameView(viewModel: container.useCases.makeTrapGameViewModel())
        case .wordRain: WordRainView(viewModel: container.useCases.makeWordRainViewModel())
        // Khám phá
        case .discover: DiscoverView()
        case .roleplay: RoleplayView(viewModel: container.useCases.makeRoleplayViewModel())
        case .aiTutor: AiTutorView(viewModel: container.useCases.makeAiTutorViewModel())
        case .hanziMap: HanziMapView(viewModel: container.useCases.makeHanziMapViewModel())
        case .toneCoach: ToneCoachView(viewModel: container.useCases.makeToneCoachViewModel())
        case .handwriting: HandwritingView(viewModel: container.useCases.makeHandwritingViewModel())
        case .mixups: MixupsView(viewModel: container.useCases.makeMixupsViewModel())
        case .examPrep: ExamPrepView(viewModel: container.useCases.makeExamPrepViewModel())
        // Hồ sơ
        case .profile: ProfileView(viewModel: container.useCases.makeProfileViewModel())
        case .settings: SettingsView(viewModel: container.useCases.makeSettingsViewModel())
        case .badges: BadgesView(viewModel: container.useCases.makeBadgesViewModel())
        case .friends: FriendsView(viewModel: container.useCases.makeFriendsViewModel())
        case .emptyFriends: EmptyFriendsView()
        case .wrapped: WrappedView(viewModel: container.useCases.makeWrappedViewModel())
        case .offline: OfflineView(viewModel: container.useCases.makeOfflineViewModel())
        case .widgets: WidgetsInfoView()
        case .myPlan: MyPlanView(viewModel: container.useCases.makeMyPlanViewModel())
        case .referral: ReferralView(viewModel: container.useCases.makeReferralViewModel())
        case .shareCard: ShareCardView(viewModel: container.useCases.makeShareCardViewModel())
        // Thanh toán
        case .premium: PremiumView(viewModel: container.useCases.makePremiumViewModel())
        case .tutors: TutorsView(viewModel: container.useCases.makeTutorsViewModel())
        case .tutorBooking(let id): TutorBookingView(viewModel: container.useCases.makeTutorBookingViewModel(id: id))
        // Trạng thái
        case .noNetwork: NoNetworkView()
        case .loadError: LoadErrorView()
        case .skeleton: HomeSkeletonView()
        }
    }
}

struct SheetDestination: View {
    let sheet: SheetRoute
    var body: some View {
        switch sheet {
        case .aiLimit: AiLimitSheet()
        }
    }
}
