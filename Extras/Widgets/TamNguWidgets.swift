import WidgetKit
import SwiftUI
import ActivityKit

// MARK: - Dữ liệu widget (app ghi vào App Group "group.vn.tamngu")

struct StudyEntry: TimelineEntry {
    let date: Date
    let word: String, reading: String, meaning: String, others: String
    let streak: Int, due: Int, minutes: Int, goal: Int

    static let sample = StudyEntry(date: .now, word: "駅", reading: "えき", meaning: "nhà ga", others: "station · 车站",
                                   streak: 12, due: 24, minutes: 15, goal: 20)
}

struct StudyProvider: TimelineProvider {
    func placeholder(in context: Context) -> StudyEntry { .sample }
    func getSnapshot(in context: Context, completion: @escaping (StudyEntry) -> Void) { completion(.sample) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<StudyEntry>) -> Void) {
        // Đổi từ mới mỗi 2 giờ (đọc danh sách từ App Group khi tích hợp thật)
        let entries = (0..<6).map { i in
            StudyEntry(date: Calendar.current.date(byAdding: .hour, value: i * 2, to: .now)!, word: "駅", reading: "えき",
                       meaning: "nhà ga", others: "station · 车站", streak: 12, due: 24, minutes: 15, goal: 20)
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

// MARK: - Widget "Từ của ngày"

struct WordOfDayWidgetView: View {
    let entry: StudyEntry
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("TỪ CỦA NGÀY").font(TNFont.ui(11, .bold)).foregroundStyle(TNColor.jaInk)
            Text(entry.word).font(TNFont.jp(46)).padding(.top, 6)
            Text("\(entry.reading) · \(entry.meaning)").font(TNFont.ui(13, .semibold))
            Spacer(minLength: 0)
            Text(entry.others).font(TNFont.ui(11)).foregroundStyle(TNColor.ink3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .containerBackground(TNColor.surface, for: .widget)
        .widgetURL(URL(string: "tamngu://word/station"))
    }
}

struct WordOfDayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "WordOfDay", provider: StudyProvider()) { WordOfDayWidgetView(entry: $0) }
            .configurationDisplayName("Từ của ngày")
            .description("Một từ mới ở cả 3 ngôn ngữ, đổi mỗi 2 giờ.")
            .supportedFamilies([.systemSmall, .accessoryRectangular])
    }
}

// MARK: - Widget "Chuỗi & ôn tập"

struct StreakWidgetView: View {
    let entry: StudyEntry
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) { Image(systemName: "flame"); Text("\(entry.streak) ngày") }.font(TNFont.ui(13, .bold))
            Text("\(entry.due) thẻ").font(TNFont.ui(30, .bold))
            Text("cần ôn hôm nay").font(TNFont.ui(12))
            Spacer(minLength: 0)
            ProgressView(value: Double(entry.minutes), total: Double(entry.goal)).tint(.white)
            Text("\(entry.minutes)/\(entry.goal) phút").font(TNFont.ui(11, .semibold))
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, alignment: .leading)
        .containerBackground(TNColor.en, for: .widget)
        .widgetURL(URL(string: "tamngu://review"))
    }
}

struct StreakWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Streak", provider: StudyProvider()) { StreakWidgetView(entry: $0) }
            .configurationDisplayName("Chuỗi & ôn tập")
            .description("Chuỗi ngày, số thẻ cần ôn và mục tiêu hôm nay.")
            .supportedFamilies([.systemSmall])
    }
}

// MARK: - Live Activity khi đang học

struct StudyActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable { var progress: Double; var endsAt: Date }
    var lessonTitle: String
}

struct StudyLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: StudyActivityAttributes.self) { ctx in
            HStack(spacing: 12) {
                TNLogo(size: 38)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Đang học · \(ctx.attributes.lessonTitle)").font(TNFont.ui(14, .bold))
                    ProgressView(value: ctx.state.progress).tint(TNColor.en)
                }
                Text(timerInterval: Date.now...ctx.state.endsAt, countsDown: true).font(TNFont.ui(20, .bold)).monospacedDigit().frame(width: 70)
            }
            .padding(16)
            .activityBackgroundTint(Color(hex: 0x16181D))
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { ctx in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { TNLogo(size: 32) }
                DynamicIslandExpandedRegion(.center) { Text(ctx.attributes.lessonTitle).font(TNFont.ui(14, .bold)) }
                DynamicIslandExpandedRegion(.trailing) { Text(timerInterval: Date.now...ctx.state.endsAt, countsDown: true).monospacedDigit().frame(width: 56) }
                DynamicIslandExpandedRegion(.bottom) { ProgressView(value: ctx.state.progress).tint(TNColor.en) }
            } compactLeading: {
                Image(systemName: "book.fill").foregroundStyle(TNColor.en)
            } compactTrailing: {
                Text(timerInterval: Date.now...ctx.state.endsAt, countsDown: true).monospacedDigit().frame(width: 44)
            } minimal: {
                Image(systemName: "book.fill").foregroundStyle(TNColor.en)
            }
        }
    }
}

@main
struct TamNguWidgetBundle: WidgetBundle {
    var body: some Widget {
        WordOfDayWidget()
        StreakWidget()
        StudyLiveActivity()
    }
}
