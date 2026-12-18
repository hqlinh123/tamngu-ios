import SwiftUI
import PresentationKit

public struct RemindersView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: RemindersViewModel
    public init(viewModel: RemindersViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScreenWithFooter {
            TNHeader("Nhắc nhở học", size: 22, onBack: { router.pop() })
            NotificationPreview(title: "Đến giờ học rồi!", time: "20:00",
                                message: "Còn 20 phút cho mục tiêu hôm nay. Bài tiếp theo: Đặt phòng khách sạn.", label: "TAM NGỮ · XEM TRƯỚC")
            TNGroup {
                VStack(alignment: .leading, spacing: 10) {
                    reminderRow(.bell, .en, "Giờ học chính", "Mỗi tối, đúng giờ đã chọn", .mainStudy).padding(0)
                    HStack(spacing: 4) {
                        Text("20:00").font(TNFont.ui(14, .bold)).foregroundStyle(TNColor.enInk)
                            .padding(.horizontal, 10).frame(height: 34).background(TNColor.enTint, in: RoundedRectangle(cornerRadius: 10))
                            .padding(.trailing, 6)
                        ForEach(viewModel.days, id: \.1) { d in
                            let on = viewModel.isStudyDay(d.1)
                            Button { viewModel.toggleDay(d.1) } label: {
                                Text(d.0).font(TNFont.ui(11, on ? .semibold : .regular))
                                    .foregroundStyle(on ? .white : TNColor.ink2)
                                    .frame(width: 34, height: 34).background(on ? TNColor.en : TNColor.subtle, in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 14).padding(.bottom, 12)
                }
                reminderRow(.cards, .ja, "Ôn tập thẻ đến hạn", "Nhắc khi có từ 10 thẻ, đúng lúc sắp quên", .dueReview)
                reminderRow(.bolt, .zh, "Luyện từ nhanh", "3 lần/ngày · 08:00 · 12:30 · 21:30", .quickWords)
                reminderRow(.flame, .streak, "Giữ chuỗi ngày", "22:00, chỉ khi hôm nay chưa học", .streakGuard)
                reminderRow(.phone, .neutral, "Từ mới trên màn khoá", "Một từ mới mỗi 2 giờ", .lockScreenWord)
            }
            TNGroup { reminderRow(.moon, .neutral, "Không làm phiền", "23:00 – 07:00", .quietHours) }
        } footer: {
            Button { router.push(.lockScreenPreview) } label: { TNIconLabel("Xem trên màn khoá", icon: .phone) }.buttonStyle(.tnOutline)
        }
        .tnScreen()
        .onChange(of: viewModel.settings) { Task { await viewModel.apply() } }
        .task { await viewModel.requestPermission() }
    }

    private func reminderRow(_ icon: TNIcon, _ tone: TNTone, _ title: String, _ sub: String, _ kind: ReminderSetting.Kind) -> some View {
        TNRow(title, subtitle: sub, leading: { TNIconBox(icon, tone: tone) }, trailing: {
            Toggle(title, isOn: Binding(get: { viewModel.isOn(kind) }, set: { viewModel.set(kind, isOn: $0) })).toggleStyle(TNToggleStyle()).labelsHidden()
        })
    }
}

#Preview {
    NavigationStack { RemindersView(viewModel: UseCases.preview.makeRemindersViewModel()) }
        .environment(Router())
}
