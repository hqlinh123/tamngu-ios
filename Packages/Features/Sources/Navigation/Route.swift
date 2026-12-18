import Foundation

/// Mọi màn trong app. View chỉ biết Route; RouteDestination ánh xạ Route → View và tạo ViewModel.
public enum Route: Hashable, Sendable {
    // Bắt đầu & tài khoản
    case welcome, languagePick, placementTest, login, signup, forgotPassword, otpVerify(email: String)
    // Học
    case home, courseMap, lesson, writing, review, speaking, dictation, sentenceBuild, fillBlank, shadowing, lessonComplete
    /// Mở một bài cụ thể trong lộ trình (id dạng "en.travel.2")
    case lessonByID(String)
    case progress, reminders, lockScreenPreview
    // Từ vựng & đọc
    case vocabulary, wordDetail(id: String), searchResults(query: String), autoDecks, emptyVocabulary
    case articles, reader(id: String)
    // Trò chơi
    case games, gameLibrary, dailyGames, matchGame, connectGame, trapGame, wordRain
    // Khám phá & công cụ
    case discover, roleplay, aiTutor, hanziMap, toneCoach, handwriting, mixups, examPrep
    // Hồ sơ & tăng trưởng
    case profile, settings, badges, friends, emptyFriends, wrapped, offline, widgets, myPlan, referral, shareCard
    // Thanh toán
    case premium, tutors, tutorBooking(id: String)
    // Trạng thái hệ thống
    case noNetwork, loadError, skeleton
}

/// Sheet trình bày từ dưới lên
public enum SheetRoute: String, Identifiable, Hashable, Sendable {
    case aiLimit
    public var id: String { rawValue }
}

/// Tab của app chính
public enum TNTabSelection: String, Hashable, Sendable, CaseIterable { case learn, vocab, games, discover, progress }

extension Route {
    /// Các route là gốc của một tab → chuyển tab thay vì push
    public var tabRoot: TNTabSelection? {
        switch self {
        case .home: return .learn
        case .vocabulary: return .vocab
        case .games: return .games
        case .discover: return .discover
        case .progress: return .progress
        default: return nil
        }
    }
}
