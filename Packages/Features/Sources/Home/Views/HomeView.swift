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
                    Text("Chào buổi sáng").font(TNFont.ui(26, .bold))
                }
                Spacer()
                Button { router.push(.reminders) } label: {
                    Image(.bell).font(.system(size: 18, weight: .semibold)).frame(width: 44, height: 44)
                        .background(TNColor.surface, in: Circle()).overlay(Circle().stroke(TNColor.line))
                        .overlay(alignment: .topTrailing) { Circle().fill(TNColor.ja).frame(width: 9, height: 9).overlay(Circle().stroke(TNColor.surface, lineWidth: 2)).offset(x: -9, y: 9) }
                }
                .buttonStyle(.plain).accessibilityLabel("Nhắc nhở học")
                Button { router.push(.profile) } label: { InitialAvatar(String(viewModel.user.name.prefix(1)), size: 44, inverse: true) }
                    .buttonStyle(.plain).accessibilityLabel("Hồ sơ")
            }

            TNSegmented(Language.allCases, selection: $viewModel.language, height: 40, dot: { $0.tone.solid }) { $0.shortName }

            // Mục tiêu hôm nay
            HStack(spacing: 16) {
                TNRing(Double(viewModel.user.todayMinutes) / Double(viewModel.user.dailyGoalMinutes)) {
                    Text("\(viewModel.user.todayMinutes)/\(viewModel.user.dailyGoalMinutes)").font(TNFont.ui(15, .bold))
                }
                VStack(alignment: .leading, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Mục tiêu hôm nay").font(TNFont.ui(15, .semibold))
                        Text("Còn \(viewModel.user.dailyGoalMinutes - viewModel.user.todayMinutes) phút để giữ chuỗi \(viewModel.user.streakDays) ngày")
                            .font(TNFont.ui(13)).foregroundStyle(TNColor.ink3)
                    }
                    HStack(spacing: 6) {
                        ForEach(weekdays.indices, id: \.self) { i in DayDot(label: weekdays[i], state: i < 3 ? .done : (i == 3 ? .today : .future)) }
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
                TNProgressBar(Double(viewModel.lesson.index - 1) / Double(viewModel.lesson.total) + 0.17, color: .white, track: .white.opacity(0.3), height: 8)
                Button { router.push(.lessonByID(viewModel.lesson.id)) } label: { TNIconLabel("Học tiếp", icon: .play) }
                    .buttonStyle(TNPrimaryButtonStyle(background: .white, foreground: Color(hex: 0x16181D), height: 48))
            }
            .foregroundStyle(.white)
            .tnCard(TNColor.en, padding: 20, radius: TNRadius.hero)

            TNSectionTitle("Ôn tập hôm nay").padding(.top, 4)
            HStack(spacing: 12) {
                ReviewTile(icon: .cards, tone: .ja, value: "\(viewModel.dueCount) từ", label: "Thẻ ghi nhớ đến hạn") { router.push(.review) }
                ReviewTile(icon: .mic, tone: .zh, value: "5 phút", label: "Luyện nói cùng AI") { router.push(.speaking) }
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
