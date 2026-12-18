import Foundation
import Domain

// Dữ liệu giữ chỗ khi màn đang tải (hiển thị dạng .redacted), không phải dữ liệu thật.

extension UserProfile {
    public static let placeholder = UserProfile(name: "Học viên", email: "", since: "", isPremium: false, premiumUntil: nil,
                                         streakDays: 0, masteredWords: 0, badges: 0, dailyGoalMinutes: 20, todayMinutes: 0,
                                         languages: [.english], referralCode: "")
}

extension Lesson {
    public static let placeholder = Lesson(id: "placeholder", unit: 1, unitTitle: "Đang tải", title: "Bài học tiếp theo",
                                    index: 1, total: 6, minutes: 8, language: .english, state: .current)
}

extension Word {
    public static let placeholder = Word(id: "placeholder", vietnamese: "…", english: "…", japanese: "…", chinese: "…")
}

extension Tutor {
    public static let placeholder = Tutor(id: "placeholder", name: "Giáo viên", initial: "G", language: .english,
                                   headline: "", tags: [], rating: 0, priceLabel: "")
}
