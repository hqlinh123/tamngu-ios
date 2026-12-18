import Foundation
import Domain

/// Dữ liệu mẫu khớp nội dung mockup — dùng cho Preview và chế độ chạy thử khi chưa có API.
public enum SampleData {
    public static let station = Word(
        id: "station", vietnamese: "nhà ga", english: "station", ipa: "/ˈsteɪ.ʃən/", japanese: "駅", kana: "えき", romaji: "eki",
        chinese: "车站", pinyin: "chēzhàn", hanViet: "trạm", partOfSpeech: "danh từ", level: "A1",
        examples: [.init("The station is five minutes away.", "Nhà ga cách đây năm phút."),
                   .init("Which station should I get off at?", "Tôi nên xuống ở ga nào?")],
        collocations: ["train station", "bus station", "gas station", "police station"], mastery: .mastered)

    public static let itinerary = Word(
        id: "itinerary", vietnamese: "lịch trình chuyến đi", english: "itinerary", ipa: "/aɪˈtɪn.ər.er.i/", japanese: "旅程", kana: "りょてい",
        chinese: "行程", pinyin: "xíngchéng", partOfSpeech: "Danh từ", level: "B2",
        examples: [.init("Our itinerary includes three days in Kyoto.", "Lịch trình của chúng tôi gồm ba ngày ở Kyoto.")], mastery: .learning)

    public static let words: [Word] = [
        station, itinerary,
        Word(id: "yoyaku", vietnamese: "đặt chỗ", english: "reservation", japanese: "予約", kana: "よやく", chinese: "预订", pinyin: "yùdìng", mastery: .learning),
        Word(id: "pianyi", vietnamese: "rẻ", english: "cheap", japanese: "安い", kana: "やすい", chinese: "便宜", pinyin: "piányi", mastery: .mastered),
        Word(id: "subway", vietnamese: "ga tàu điện ngầm", english: "subway station", japanese: "地下鉄の駅", chinese: "地铁站", pinyin: "dìtiězhàn"),
        Word(id: "platform", vietnamese: "sân ga", english: "platform", japanese: "ホーム", chinese: "站台", pinyin: "zhàntái"),
        Word(id: "depart", vietnamese: "ga đi / đến", english: "departure / arrival", japanese: "出発 / 到着", chinese: "出发 / 到达"),
    ]

    public static let user = UserProfile(
        name: "Linh", email: "linh@email.com", since: "Học từ tháng 3/2026", isPremium: false, premiumUntil: nil,
        streakDays: 12, masteredWords: 418, badges: 23, dailyGoalMinutes: 20, todayMinutes: 15,
        languages: [.english, .japanese], referralCode: "LINH-7K2Q")

    public static let currentLesson = Lesson(id: "en-u4-l3", unit: 4, unitTitle: "Du lịch", title: "Đặt phòng khách sạn",
                                             index: 3, total: 6, minutes: 8, language: .english, state: .current)

    public static let courseMap: [Lesson] = [
        Lesson(id: "en-u4-l1", unit: 4, unitTitle: "Du lịch", title: "Ở sân bay", index: 1, total: 6, minutes: 8, language: .english, state: .done),
        Lesson(id: "en-u4-l2", unit: 4, unitTitle: "Du lịch", title: "Hỏi đường", index: 2, total: 6, minutes: 7, language: .english, state: .done),
        currentLesson,
        Lesson(id: "en-u4-l4", unit: 4, unitTitle: "Du lịch", title: "Gọi món", index: 4, total: 6, minutes: 8, language: .english, state: .locked),
        Lesson(id: "en-u4-chest", unit: 4, unitTitle: "Du lịch", title: "Rương thưởng", index: 5, total: 6, minutes: 0, language: .english, state: .reward),
    ]

    public static let languageProgress: [LanguageProgress] = [
        .init(language: .english, label: "IELTS 5.5 → 6.5", value: 0.64),
        .init(language: .japanese, label: "N5 · 42% đến N4", value: 0.42),
        .init(language: .chinese, label: "HSK 1 · 28% đến HSK 2", value: 0.28),
    ]

    public static let weeklyMinutes = [22, 18, 26, 15, 0, 0, 0]

    public static let decks: [Deck] = [
        .init(id: "travel", title: "Du lịch", subtitle: "120 từ · 64%", wordCount: 120, progress: 0.64, source: .topic, icon: "airplane"),
        .init(id: "office", title: "Công sở", subtitle: "90 từ · 31%", wordCount: 90, progress: 0.31, source: .topic, icon: "briefcase"),
        .init(id: "food", title: "Ẩm thực", subtitle: "75 từ · 12%", wordCount: 75, progress: 0.12, source: .topic, icon: "fork.knife"),
    ]

    public static let autoDecks: [Deck] = [
        .init(id: "mistakes", title: "Từ bạn hay sai", subtitle: "18 từ · Anh, Nhật, Trung", wordCount: 18, source: .mistakes, icon: "target"),
        .init(id: "article", title: "Từ trong bài báo đã đọc", subtitle: "12 từ · Nhật · từ bài Tsukiji", wordCount: 12, source: .article, icon: "市"),
        .init(id: "itjob", title: "Phỏng vấn lập trình viên", subtitle: "30 từ · Anh · theo mục tiêu của bạn", wordCount: 30, source: .goal, icon: "briefcase"),
        .init(id: "airport", title: "Sân bay & khách sạn", subtitle: "25 từ · cả 3 ngôn ngữ", wordCount: 25, source: .topic, icon: "airplane"),
    ]

    public static let articles: [Article] = [
        .init(id: "tsukiji", language: .japanese, title: "築地の朝", vietnameseTitle: "Buổi sáng ở chợ Tsukiji", level: "N4", minutes: 3, glyph: "朝"),
        .init(id: "cafe", language: .english, title: "A slow morning in a city café", vietnameseTitle: "Một buổi sáng chậm ở quán cà phê", level: "B1", minutes: 4, glyph: "Aa"),
        .init(id: "gaotie", language: .chinese, title: "坐高铁去旅行", vietnameseTitle: "Đi du lịch bằng tàu cao tốc", level: "HSK 3", minutes: 5, glyph: "车"),
        .init(id: "konbini", language: .japanese, title: "コンビニの一日", vietnameseTitle: "Một ngày ở cửa hàng tiện lợi", level: "N5", minutes: 2, glyph: "店"),
    ]

    public static let games: [GameInfo] = [
        .init(id: "g1", kind: .triple, title: "Ghép bộ ba", tag: "Đọc · 3 thứ tiếng"),
        .init(id: "g2", kind: .connect, title: "Nối dây tam ngữ", tag: "Đọc · MỚI", isNew: true),
        .init(id: "g3", kind: .trap, title: "Cặp bẫy Nhật–Trung", tag: "Đọc · MỚI", isNew: true),
        .init(id: "g4", kind: .rain, title: "Mưa chữ", tag: "Tốc độ · MỚI", isNew: true),
        .init(id: "g5", kind: .kana, title: "Bong bóng Kana", tag: "Nghe · Nhật"),
        .init(id: "g6", kind: .radical, title: "Ghép bộ thủ", tag: "Viết · Trung"),
        .init(id: "g7", kind: .wordle, title: "Đoán từ 5 chữ", tag: "Đọc · Anh"),
        .init(id: "g8", kind: .typing, title: "Đua gõ phím", tag: "Tốc độ"),
        .init(id: "g9", kind: .sentence, title: "Xếp câu 3 thứ tiếng", tag: "Viết · MỚI", isNew: true),
        .init(id: "g10", kind: .listen, title: "Nghe 3 giọng", tag: "Nghe · MỚI", isNew: true),
        .init(id: "g11", kind: .bingo, title: "Bingo tam ngữ", tag: "Nhóm · MỚI", isNew: true),
        .init(id: "g12", kind: .versus, title: "Đấu 1 vs 1", tag: "Đối kháng"),
    ]

    public static let dailyGames: [DailyGame] = [
        .init(id: "d1", kind: .connect, title: "Nối dây: 8 từ du lịch", source: "Từ bộ Du lịch bạn đang học", score: "920"),
        .init(id: "d2", kind: .trap, title: "Cặp bẫy: 市場 · 市场", source: "Từ bài báo Tsukiji bạn đã đọc", score: "8/8"),
        .init(id: "d3", kind: .rain, title: "Mưa chữ: từ bạn hay sai", source: "18 từ · cả 3 ngôn ngữ"),
        .init(id: "d4", kind: .sentence, title: "Xếp câu: hội thoại khách sạn", source: "Câu từ Unit 4 · Anh, Nhật"),
        .init(id: "d5", kind: .typing, title: "Thử thách 60 giây: Hán tự", source: "Hán tự có cả ở Nhật và Trung"),
    ]

    public static let badges: [Badge] = [
        .init(id: "b1", title: "Chuỗi 7 ngày", detail: "12/2026", icon: "flame", unlocked: true),
        .init(id: "b2", title: "100 từ đầu tiên", detail: "04/2026", icon: "book", unlocked: true),
        .init(id: "b3", title: "Đọc 10 bài báo", detail: "11/2026", icon: "newspaper", unlocked: true),
        .init(id: "b4", title: "Cú đêm", detail: "Học sau 22h", icon: "moon", unlocked: true),
        .init(id: "b5", title: "Tam ngữ", detail: "Cả 3 trong 1 ngày", icon: "sparkles", unlocked: true),
        .init(id: "b6", title: "Bậc thầy Kana", detail: "09/2026", icon: "checkmark", unlocked: true),
        .init(id: "b7", title: "Chuỗi 100 ngày", detail: "Còn 88 ngày", icon: "lock", unlocked: false),
        .init(id: "b8", title: "500 Hán tự", detail: "Còn 212 chữ", icon: "lock", unlocked: false),
        .init(id: "b9", title: "Sẵn sàng IELTS", detail: "Đạt 6.5 thi thử", icon: "lock", unlocked: false),
    ]

    public static let leaderboard: [LeaderboardEntry] = [
        .init(rank: 1, name: "Yuki", xp: 1320), .init(rank: 2, name: "Minh", xp: 1180), .init(rank: 3, name: "Wei", xp: 990),
        .init(rank: 4, name: "Linh (bạn)", xp: 840, isMe: true), .init(rank: 5, name: "Hà", xp: 810), .init(rank: 6, name: "Tuấn", xp: 640),
    ]

    public static let tutors: [Tutor] = [
        .init(id: "t1", name: "Cô Thảo", initial: "T", language: .english, headline: "Tiếng Anh · luyện IELTS Speaking", tags: ["IELTS 8.0", "6 năm dạy", "Phát âm"], rating: 4.9, priceLabel: "[GIÁ]"),
        .init(id: "t2", name: "Thầy Kenji", initial: "K", language: .japanese, headline: "Tiếng Nhật · người Nhật bản xứ", tags: ["Giao tiếp", "JLPT N3–N1", "Nói tiếng Việt"], rating: 4.8, priceLabel: "[GIÁ]"),
        .init(id: "t3", name: "Cô Lâm Hoa", initial: "H", language: .chinese, headline: "Tiếng Trung · luyện HSK, thanh điệu", tags: ["HSK 6", "Pinyin", "Người mới"], rating: 4.9, priceLabel: "[GIÁ]"),
    ]

    public static let payments: [PaymentRecord] = [
        .init(id: "p1", title: "Premium · Theo năm", detail: "17/12/2026 · Tài khoản Tam Ngữ", amount: "[GIÁ]"),
        .init(id: "p2", title: "Học 1-1 · Cô Thảo", detail: "17/12/2026 · Ví MoMo", amount: "[GIÁ]"),
        .init(id: "p3", title: "Học 1-1 · Thầy Kenji", detail: "10/12/2026 · VNPay QR", amount: "[GIÁ]"),
    ]

    public static let reminders: [ReminderSetting] = [
        .init(kind: .mainStudy, isOn: true, hour: 20, minute: 0),
        .init(kind: .dueReview, isOn: true, hour: 19, minute: 0, weekdays: Set(1...7)),
        .init(kind: .quickWords, isOn: true, hour: 8, minute: 0, weekdays: Set(1...7)),
        .init(kind: .streakGuard, isOn: true, hour: 22, minute: 0, weekdays: Set(1...7)),
        .init(kind: .lockScreenWord, isOn: false, hour: 9, minute: 0, weekdays: Set(1...7)),
        .init(kind: .quietHours, isOn: true, hour: 23, minute: 0, weekdays: Set(1...7)),
    ]

    public static let roleplayOpening: [ChatMessage] = [
        .init(role: .assistant, text: "いらっしゃいませ！ご注文は？", translation: "Xin mời! Quý khách gọi gì ạ?"),
        .init(role: .user, text: "ラーメンをひとつください。"),
        .init(role: .correction, text: "Rất tự nhiên! Lịch sự hơn: ラーメンを一つお願いします。"),
        .init(role: .assistant, text: "醤油と味噌、どちらがいいですか？", translation: "Vị shoyu hay miso ạ?"),
    ]
}
