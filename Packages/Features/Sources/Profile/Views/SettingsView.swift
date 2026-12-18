import SwiftUI
import PresentationKit

public struct SettingsView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: SettingsViewModel
    @AppStorage(TNAppearance.storageKey) private var appearance = TNAppearance.default
    public init(viewModel: SettingsViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScroll(spacing: 10) {
            TNHeader("Cài đặt", onBack: { router.pop() })
            TNCaps("Ngôn ngữ & chữ viết")
            TNGroup {
                TNRow("Chữ tiếng Trung", leading: { TNIconBox(text: "中", font: TNFont.zh(16), tone: .zh) }, trailing: { TNValueChevron(viewModel.simplified ? "Giản thể" : "Phồn thể") })
                    .onTapGesture { viewModel.simplified.toggle() }
                toggleRow("Furigana", "Hiện cách đọc trên Kanji", TNIconBox(text: "あ", font: TNFont.jp(16), tone: .ja), $viewModel.furigana)
                toggleRow("Romaji", "Phiên âm Latinh cho tiếng Nhật", TNIconBox(text: "A", tone: .ja), $viewModel.romaji)
                toggleRow("Âm Hán Việt", "Hiện dưới mọi Hán tự", TNIconBox(text: "Vi", tone: .en), $viewModel.hanViet)
            }
            TNCaps("Âm thanh")
            TNGroup {
                TNRow("Tốc độ đọc", leading: { TNIconBox(.speaker, tone: .en) }, trailing: { TNValueChevron(String(format: "%.1f×", viewModel.speed)) })
                TNRow("Giọng đọc", leading: { TNIconBox(.mic, tone: .en) }, trailing: { TNValueChevron("Nữ · Tokyo") })
                toggleRow("Âm hiệu ứng", nil, TNIconBox(.bell, tone: .en), $viewModel.sfx)
            }
            TNCaps("Hiển thị")
            TNGroup {
                Menu {
                    Picker("Giao diện", selection: $appearance) {
                        ForEach(TNAppearance.allCases) { Text($0.title).tag($0) }
                    }
                } label: {
                    TNRow("Giao diện", leading: { TNIconBox(.moon, tone: .neutral) }, trailing: { TNValueChevron(appearance.title) })
                }
                .buttonStyle(.plain)
                .accessibilityValue(appearance.title)
                VStack(spacing: 0) {
                    TNRow("Cỡ chữ", leading: { TNIconBox(text: "Aa", font: TNFont.ui(13, .bold), tone: .neutral) }, trailing: { EmptyView() })
                    HStack(spacing: 12) {
                        Text("A").font(TNFont.ui(13)); Slider(value: $viewModel.fontScale).tint(TNColor.en); Text("A").font(TNFont.ui(20, .semibold))
                    }
                    .padding(.horizontal, 14).padding(.bottom, 14)
                }
            }
            TNCaps("Thông báo & dữ liệu")
            TNGroup {
                linkRow(.bell, .warning, "Nhắc nhở học", "4 lịch nhắc đang bật", .reminders)
                linkRow(.download, .zh, "Học offline", "715 MB đã tải", .offline)
            }
            TNCaps("Tài khoản")
            TNGroup {
                linkRow(.crown, .warning, "Gói & hoá đơn", "Premium · đến 17/12/2027", .myPlan)
                TNRow("Đổi mật khẩu") { TNIconBox(.lock, tone: .neutral) }
                Button { Task { await viewModel.signOut(); router.authFlow = [.login] } } label: { TNRow("Đăng xuất") { TNIconBox(.logout, tone: .neutral) } }
                    .buttonStyle(.plain)
                Button { viewModel.confirmDelete = true } label: {
                    TNRow("Xoá tài khoản", subtitle: "Xoá vĩnh viễn dữ liệu học, không thể khôi phục", titleColor: TNColor.jaInk,
                          leading: { TNIconBox(.trash, tone: .ja) }, trailing: { EmptyView() })
                }
                .buttonStyle(.plain)
            }
        }
        .tnScreen()
        .confirmationDialog("Xoá vĩnh viễn tài khoản và toàn bộ dữ liệu học?", isPresented: $viewModel.confirmDelete, titleVisibility: .visible) {
            Button("Xoá tài khoản", role: .destructive) { router.authFlow = [.welcome] }
            Button("Huỷ", role: .cancel) {}
        }
    }

    private func toggleRow<L: View>(_ t: String, _ s: String?, _ leading: L, _ b: Binding<Bool>) -> some View {
        TNRow(t, subtitle: s, leading: { leading }, trailing: { Toggle(t, isOn: b).toggleStyle(TNToggleStyle()).labelsHidden() })
    }
    private func linkRow(_ i: TNIcon, _ tone: TNTone, _ t: String, _ s: String, _ r: Route) -> some View {
        Button { router.push(r) } label: { TNRow(t, subtitle: s) { TNIconBox(i, tone: tone) } }.buttonStyle(.plain)
    }
}

#Preview {
    NavigationStack { SettingsView(viewModel: UseCases.preview.makeSettingsViewModel()) }
        .environment(Router())
}
