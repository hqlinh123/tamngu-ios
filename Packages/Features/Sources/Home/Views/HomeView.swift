import SwiftUI
import PresentationKit

public struct HomeView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: HomeViewModel
    public init(viewModel: HomeViewModel) { _viewModel = State(initialValue: viewModel) }

    private let weekdays = ["T2", "T3", "T4", "T5", "T6", "T7", "CN"]

    public var body: some View {
        TNScroll {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Locale(identifier: "vi_VN"))))
                        .font(TNFont.ui(13)).foregroundStyle(TNColor.ink3)
                    Text(viewModel.greeting).font(TNFont.ui(26, .bold)).lineLimit(1).minimumScaleFactor(0.7)
                }
                Spacer()
                Button { router.push(.reminders) } label: {
                    Image(.bell).font(.system(size: 18, weight: .semibold)).frame(width: 44, height: 44)
                        .background(TNColor.surface, in: Circle()).overlay(Circle().stroke(TNColor.line))
                }
                .buttonStyle(.plain).accessibilityLabel("Nhắc nhở học")
                Button { router.push(.profile) } label: { InitialAvatar(String(viewModel.user.name.prefix(1)), size: 44, inverse: true) }
                    .buttonStyle(.plain).accessibilityLabel("Hồ sơ")
            }

            TNSegmented(Language.allCases, selection: $viewModel.language, height: 40, dot: { $0.tone.solid }) { $0.shortName }

            // Mục tiêu hôm nay
            HStack(spacing: 16) {
                TNRing(min(1, viewModel.goalProgress)) {
                    VStack(spacing: 0) {
                        Text("\(viewModel.user.todayMinutes)").font(TNFont.ui(18, .bold))
                        Text("/\(viewModel.user.dailyGoalMinutes) phút").font(TNFont.ui(10)).foregroundStyle(TNColor.ink3)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Đã học \(viewModel.user.todayMinutes) trên \(viewModel.user.dailyGoalMinutes) phút hôm nay")
                }
                VStack(alignment: .leading, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Mục tiêu hôm nay").font(TNFont.ui(15, .semibold))
                        Text(viewModel.goalText)
                            .font(TNFont.ui(13)).foregroundStyle(TNColor.ink3)
                    }
                    HStack(spacing: 6) {
                        ForEach(weekdays.indices, id: \.self) { i in
                            let s = viewModel.weekStates[i]
                            DayDot(label: weekdays[i], state: s == .done ? .done : (s == .today ? .today : .future), isToday: i == viewModel.todayIndex)
                        }
                    }
                }
            }
            .tnCard(padding: 16)

            // Tiếp tục học
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Button { router.push(.courseMap) } label: {
                        Text("UNIT \(viewModel.lesson.unit) · \(viewModel.lesson.unitTitle.uppercased()) · XEM LỘ TRÌNH ›").font(TNFont.ui(12, .semibold)).tracking(0.6)
                    }
                    .buttonStyle(.plain)
                    Text(viewModel.lesson.title).font(TNFont.ui(22, .bold))
                    Text("Bài \(viewModel.lesson.index) / \(viewModel.lesson.total) · khoảng \(viewModel.lesson.minutes) phút").font(TNFont.ui(14))
                }
                TNProgressBar(viewModel.lesson.total == 0 ? 0 : Double(viewModel.lesson.index - 1) / Double(viewModel.lesson.total), color: .white, track: .white.opacity(0.3), height: 8)
                Button { router.push(.lessonByID(viewModel.lesson.id)) } label: { TNIconLabel("Học tiếp", icon: .play) }
                    .buttonStyle(TNPrimaryButtonStyle(background: .white, foreground: Color(hex: 0x16181D), height: 48))
            }
            .foregroundStyle(.white)
            .tnCard(TNColor.en, padding: 20, radius: TNRadius.hero)

            TNSectionTitle("Ôn tập hôm nay").padding(.top, 4)
            HStack(spacing: 12) {
                ReviewTile(icon: .cards, tone: .ja, value: "\(viewModel.dueCount) từ", label: "Thẻ ghi nhớ đến hạn") { router.push(.review) }
                ReviewTile(icon: .mic, tone: .zh, value: "6 câu", label: "Luyện nói theo câu mẫu") { router.push(.speaking) }
            }
        }
        .tnScreen()
        .redacted(reason: viewModel.isLoading ? .placeholder : [])
        .task { await viewModel.load() }
        .onChange(of: viewModel.language) { Task { await viewModel.load() } }
        .refreshable { await viewModel.load() }
    }
}

#Preview {
    NavigationStack { HomeView(viewModel: UseCases.preview.makeHomeViewModel()) }
        .environment(Router())
}
