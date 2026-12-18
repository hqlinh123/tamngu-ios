import SwiftUI
import PresentationKit

public struct RemindersView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: RemindersViewModel
    public init(viewModel: RemindersViewModel) { _viewModel = State(initialValue: viewModel) }

    @Environment(\.openURL) private var openURL

    public var body: some View {
        TNScreenWithFooter {
            TNHeader("Nhắc nhở học", size: 22, onBack: { router.pop() })
            if viewModel.notificationsAllowed == false {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Thông báo của Tam Ngữ đang tắt").font(TNFont.ui(15, .bold))
                    Text("Bật lại trong Cài đặt iPhone để nhận nhắc học.").font(TNFont.ui(13)).foregroundStyle(TNColor.ink2)
                    Button("Mở Cài đặt") { if let u = URL(string: "app-settings:") { openURL(u) } }.buttonStyle(.tnSmallSoft)
                }
                .tnCard(TNColor.warningTint)
            }
            if let p = viewModel.preview {
                NotificationPreview(title: p.title, time: ReminderSetting.clock(Calendar.current.component(.hour, from: p.date) * 60 + Calendar.current.component(.minute, from: p.date)),
                                    message: p.body, label: "TAM NGỮ · XEM TRƯỚC")
            }
            TNGroup {
                VStack(alignment: .leading, spacing: 10) {
                    reminderRow(.bell, .en, "Giờ học chính", .mainStudy).padding(0)
                    if viewModel.isOn(.mainStudy) {
                        HStack(spacing: 4) {
                            timePicker("Giờ học chính", viewModel.time(.mainStudy)) { viewModel.setTime(.mainStudy, $0) }.padding(.trailing, 6)
                            ForEach(viewModel.days, id: \.1) { d in
                                let on = viewModel.isStudyDay(d.1)
                                Button { viewModel.toggleDay(d.1) } label: {
                                    Text(d.0).font(TNFont.ui(11, on ? .semibold : .regular))
                                        .foregroundStyle(on ? .white : TNColor.ink2)
                                        .frame(width: 34, height: 34).background(on ? TNColor.en : TNColor.subtle, in: Circle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(d.0 == "CN" ? "Chủ Nhật" : "Thứ \(d.0.dropFirst())")
                                .accessibilityAddTraits(on ? .isSelected : [])
                            }
                        }
                        .padding(.horizontal, 14).padding(.bottom, 12)
                    }
                }
                VStack(alignment: .leading, spacing: 0) {
                    reminderRow(.cards, .ja, "Ôn tập thẻ đến hạn", .dueReview)
                    if viewModel.isOn(.dueReview) {
                        HStack {
                            timePicker("Giờ nhắc ôn thẻ", viewModel.time(.dueReview)) { viewModel.setTime(.dueReview, $0) }
                            Spacer()
                            Stepper("Từ \(viewModel.minDueCards) thẻ", value: Binding(get: { viewModel.minDueCards }, set: { viewModel.setMinDueCards($0) }), in: 1...100, step: 5)
                                .font(TNFont.ui(13)).fixedSize()
                        }
                        .padding(.horizontal, 14).padding(.bottom, 12)
                    }
                }
                VStack(alignment: .leading, spacing: 0) {
                    reminderRow(.bolt, .zh, "Luyện từ nhanh", .quickWords)
                    if viewModel.isOn(.quickWords) {
                        HStack(spacing: 8) {
                            ForEach(0..<3, id: \.self) { i in
                                timePicker("Giờ luyện từ \(i + 1)", viewModel.quickTime(i)) { viewModel.setQuickTime(i, $0) }
                            }
                        }
                        .padding(.horizontal, 14).padding(.bottom, 12)
                    }
                }
                VStack(alignment: .leading, spacing: 0) {
                    reminderRow(.flame, .streak, "Giữ chuỗi ngày", .streakGuard)
                    if viewModel.isOn(.streakGuard) {
                        timePicker("Giờ nhắc giữ chuỗi", viewModel.time(.streakGuard)) { viewModel.setTime(.streakGuard, $0) }
                            .padding(.horizontal, 14).padding(.bottom, 12)
                    }
                }
                VStack(alignment: .leading, spacing: 0) {
                    reminderRow(.phone, .neutral, "Từ mới trên màn khoá", .lockScreenWord)
                    if viewModel.isOn(.lockScreenWord) {
                        HStack {
                            timePicker("Bắt đầu từ", viewModel.time(.lockScreenWord)) { viewModel.setTime(.lockScreenWord, $0) }
                            Spacer()
                            Stepper("Mỗi \(viewModel.everyHours) giờ", value: Binding(get: { viewModel.everyHours }, set: { viewModel.setEveryHours($0) }), in: 1...6)
                                .font(TNFont.ui(13)).fixedSize()
                        }
                        .padding(.horizontal, 14).padding(.bottom, 12)
                    }
                }
            }
            TNGroup {
                VStack(alignment: .leading, spacing: 0) {
                    reminderRow(.moon, .neutral, "Không làm phiền", .quietHours)
                    if viewModel.isOn(.quietHours) {
                        HStack(spacing: 8) {
                            timePicker("Bắt đầu không làm phiền", viewModel.time(.quietHours)) { viewModel.setTime(.quietHours, $0) }
                            Text("–").foregroundStyle(TNColor.ink3)
                            timePicker("Kết thúc không làm phiền", viewModel.time(.quietHours, end: true)) { viewModel.setTime(.quietHours, $0, end: true) }
                        }
                        .padding(.horizontal, 14).padding(.bottom, 12)
                    }
                }
            }
            Text(viewModel.saving ? "Đang lưu…" : "Cài đặt lưu theo tài khoản và áp dụng trên mọi máy bạn đăng nhập. Nội dung thông báo lấy từ bài và từ bạn đang học.")
                .font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
        } footer: {
            Button { router.push(.lockScreenPreview) } label: { TNIconLabel("Xem trên màn khoá", icon: .phone) }.buttonStyle(.tnOutline)
        }
        .tnScreen()
        .task { await viewModel.load() }
        .animation(.snappy, value: viewModel.settings)
    }

    private func reminderRow(_ icon: TNIcon, _ tone: TNTone, _ title: String, _ kind: ReminderSetting.Kind) -> some View {
        TNRow(title, subtitle: viewModel.subtitle(kind), leading: { TNIconBox(icon, tone: tone) }, trailing: {
            Toggle(title, isOn: Binding(get: { viewModel.isOn(kind) }, set: { viewModel.set(kind, isOn: $0) })).toggleStyle(TNToggleStyle()).labelsHidden()
        })
    }

    private func timePicker(_ label: String, _ value: Date, _ set: @escaping (Date) -> Void) -> some View {
        DatePicker(label, selection: Binding(get: { value }, set: set), displayedComponents: .hourAndMinute)
            .labelsHidden()
            .environment(\.locale, Locale(identifier: "vi_VN"))
            .tint(TNColor.en)
            .accessibilityLabel(label)
    }
}

#Preview {
    NavigationStack { RemindersView(viewModel: UseCases.preview.makeRemindersViewModel()) }
        .environment(Router())
}
