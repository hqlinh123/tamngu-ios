import XCTest
@testable import Domain

final class ReminderPlannerTests: XCTestCase {
    var cal: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh")!; return c }()
    /// Thứ Sáu 18/12/2026 15:00 giờ Việt Nam
    var now: Date { cal.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 15))! }
    let word = Word(id: "station", vietnamese: "nhà ga", english: "station", japanese: "駅", kana: "えき", chinese: "车站", pinyin: "chēzhàn")

    func ctx(minutesToday: Int = 0, streak: Int = 4, due: [Date] = []) -> ReminderContext {
        ReminderContext(now: now, calendar: cal, dailyGoalMinutes: 20, minutesToday: minutesToday, streak: streak,
                        nextLessonTitle: "Đặt phòng khách sạn", dueDates: due, words: [word], language: .japanese)
    }
    func only(_ kinds: ReminderSetting.Kind...) -> [ReminderSetting] {
        ReminderSetting.defaults.map { var s = $0; s.isOn = kinds.contains(s.kind) || s.kind == .quietHours; return s }
    }
    func hm(_ d: Date) -> String { ReminderSetting.clock(cal.component(.hour, from: d) * 60 + cal.component(.minute, from: d)) }

    func testMainStudyUsesRealProgressAndWeekdays() {
        let plan = ReminderPlanner.plan(only(.mainStudy), config: .standard, context: ctx(minutesToday: 5))
        // Thứ Sáu 18 (còn 15 phút), Thứ Bảy/Chủ Nhật nghỉ, Thứ Hai 21 (đủ 20 phút)
        XCTAssertEqual(plan.map { cal.component(.day, from: $0.date) }, [18, 21])
        XCTAssertEqual(plan[0].title, "Đến giờ học rồi!")
        XCTAssertEqual(plan[0].body, "Còn 15 phút cho mục tiêu hôm nay. Bài tiếp theo: Đặt phòng khách sạn.")
        XCTAssertTrue(plan[1].body.hasPrefix("Còn 20 phút"))
        XCTAssertEqual(hm(plan[0].date), "20:00")
    }

    func testSkipsTodayWhenGoalDoneOrTimePassed() {
        let done = ReminderPlanner.plan(only(.mainStudy), config: .standard, context: ctx(minutesToday: 25))
        XCTAssertFalse(done.contains { cal.component(.day, from: $0.date) == 18 })
        var late = only(.mainStudy); late[0].hour = 9
        let passed = ReminderPlanner.plan(late, config: .standard, context: ctx())
        XCTAssertFalse(passed.contains { cal.component(.day, from: $0.date) == 18 })
    }

    func testStreakGuardOnlyWhenNotStudiedToday() {
        let notYet = ReminderPlanner.plan(only(.streakGuard), config: .standard, context: ctx(minutesToday: 0, streak: 4))
        XCTAssertEqual(notYet.first.map { cal.component(.day, from: $0.date) }, 18)
        XCTAssertEqual(notYet.first?.title, "Giữ chuỗi 4 ngày nhé")
        let studied = ReminderPlanner.plan(only(.streakGuard), config: .standard, context: ctx(minutesToday: 10, streak: 5))
        XCTAssertEqual(studied.first.map { cal.component(.day, from: $0.date) }, 19)
        XCTAssertEqual(studied.first?.title, "Giữ chuỗi 6 ngày nhé")
        let noStreak = ReminderPlanner.plan(only(.streakGuard), config: .standard, context: ctx(minutesToday: 0, streak: 0))
        XCTAssertTrue(noStreak.isEmpty)
    }

    func testDueReviewNeedsThreshold() {
        let few = ReminderPlanner.plan(only(.dueReview), config: .standard, context: ctx(due: Array(repeating: now, count: 9)))
        XCTAssertTrue(few.isEmpty)
        let many = ReminderPlanner.plan(only(.dueReview), config: .standard, context: ctx(due: Array(repeating: now, count: 12)))
        XCTAssertEqual(many.first?.title, "12 thẻ sắp quên")
    }

    func testQuietHoursAcrossMidnightAndWordContent() {
        var s = only(.quickWords)
        s[2].times = [420, 750, 1410] // 07:00, 12:30, 23:30 — 23:30 rơi vào không làm phiền
        let plan = ReminderPlanner.plan(s, config: .standard, context: ctx(), days: 2)
        XCTAssertEqual(Set(plan.map { hm($0.date) }), ["07:00", "12:30"])
        XCTAssertEqual(plan.first?.title, "Từ mới: 駅")
        XCTAssertEqual(plan.first?.body, "えき · nhà ga · station · 车站")
        XCTAssertTrue(ReminderPlanner.isQuiet(23 * 60 + 30, start: 23 * 60, end: 7 * 60))
        XCTAssertTrue(ReminderPlanner.isQuiet(6 * 60, start: 23 * 60, end: 7 * 60))
        XCTAssertFalse(ReminderPlanner.isQuiet(7 * 60, start: 23 * 60, end: 7 * 60))
        XCTAssertTrue(ReminderPlanner.isQuiet(13 * 60, start: 12 * 60, end: 14 * 60))
    }

    func testTemplatesFromCMSAndLimit() {
        var cfg = ReminderConfig.standard
        cfg.templates["mainStudy"] = ReminderTemplate(title: "Học thôi {chua_co}!", body: "{bai} đang chờ")
        let plan = ReminderPlanner.plan(only(.mainStudy), config: cfg, context: ctx())
        XCTAssertEqual(plan.first?.title, "Học thôi {chua_co}!") // biến lạ giữ nguyên để người soạn thấy lỗi
        XCTAssertEqual(plan.first?.body, "Đặt phòng khách sạn đang chờ")
        var all = ReminderSetting.defaults.map { var s = $0; s.isOn = true; s.everyHours = 1; return s }
        all[0].weekdays = Set(1...7)
        XCTAssertLessThanOrEqual(ReminderPlanner.plan(all, config: .standard, context: ctx(), days: 7).count, 60)
    }

    func testMergeKeepsNewestReminderSettings() {
        var a = LearnerProgress(); a.reminders = ReminderSetting.defaults; a.remindersUpdatedAt = now
        var b = LearnerProgress(); var changed = ReminderSetting.defaults; changed[0].hour = 6
        b.reminders = changed; b.remindersUpdatedAt = now.addingTimeInterval(60)
        XCTAssertEqual(a.merged(with: b).reminders?[0].hour, 6)
        XCTAssertEqual(b.merged(with: a).reminders?[0].hour, 6)
        let fresh = LearnerProgress()
        XCTAssertEqual(fresh.merged(with: a).reminders, a.reminders)
    }

    func testNormalizedFillsMissingKindsFromOldSave() {
        let old = [ReminderSetting(kind: .mainStudy, isOn: false, hour: 7, minute: 30)]
        let n = ReminderSetting.normalized(old)
        XCTAssertEqual(n.count, ReminderSetting.Kind.allCases.count)
        XCTAssertEqual(n[0].hour, 7); XCTAssertFalse(n[0].isOn)
    }
}
