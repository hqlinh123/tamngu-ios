import SwiftUI
import PresentationKit

public struct ProfileView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: ProfileViewModel
    public init(viewModel: ProfileViewModel) { _viewModel = State(initialValue: viewModel) }

    private let tools: [(Route, String, TNTone, TNIcon?, String?)] = [
        (.hanziMap, "Bản đồ Hán tự", .zh, nil, "学"), (.toneCoach, "Thanh điệu", .ja, .wave, nil),
        (.handwriting, "Viết tay tra từ", .en, .pen, nil), (.mixups, "Sổ nhầm lẫn", .warning, .alert, nil),
        (.examPrep, "Luyện thi", .en, .target, nil), (.aiTutor, "Gia sư AI", .success, .sparkle, nil),
        (.widgets, "Widget & Siri", .ja, .phone, nil), (.tutors, "Học 1-1 giáo viên", .zh, .video, nil)]

    public var body: some View {
        TNScroll {
            HStack {
                TNCircleButton(.back, label: "Quay lại") { router.pop() }
                Spacer()
                TNCircleButton(.gear, label: "Cài đặt") { router.push(.settings) }
            }
            HStack(spacing: 16) {
                InitialAvatar(String(viewModel.user.name.prefix(1)), size: 72, inverse: true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(viewModel.user.name).font(TNFont.ui(24, .bold))
                    Text("\(viewModel.user.since) · \(viewModel.user.isPremium ? "Premium" : "Gói miễn phí")").font(TNFont.ui(13)).foregroundStyle(TNColor.ink3)
                    if !viewModel.user.isPremium {
                        Button { router.push(.premium) } label: {
                            TNIconLabel("Nâng cấp Premium", icon: .crown).font(TNFont.ui(13, .bold)).foregroundStyle(TNColor.warningInk)
                                .padding(.horizontal, 12).frame(height: 32).background(TNColor.warningTint, in: RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(.plain).padding(.top, 6)
                    }
                }
            }
            HStack(spacing: 10) {
                TNStatTile("\(viewModel.user.streakDays)", "ngày liên tiếp", color: TNColor.streakInk)
                TNStatTile("\(viewModel.user.masteredWords)", "từ đã thuộc")
                TNStatTile("\(viewModel.user.badges)", "huy hiệu")
            }
            TNSectionTitle("Công cụ học")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 14) {
                ForEach(tools.indices, id: \.self) { i in
                    let t = tools[i]
                    Button { router.push(t.0) } label: {
                        VStack(spacing: 6) {
                            if let txt = t.4 { TNIconBox(text: txt, font: TNFont.zh(22), tone: t.2, size: 48, radius: 14) }
                            else if let ic = t.3 { TNIconBox(ic, tone: t.2, size: 48, radius: 14) }
                            Text(t.1).font(TNFont.ui(11, .semibold)).multilineTextAlignment(.center).lineLimit(2, reservesSpace: true)
                        }
                        .foregroundStyle(TNColor.ink)
                    }
                    .buttonStyle(.plain)
                }
            }
            TNGroup {
                navRow(.trophy, .warning, "Thành tích & linh vật", "23 huy hiệu · Ngữ cấp 7", .badges)
                navRow(.users, .en, "Bạn bè & xếp hạng", "Giải Bạc · hạng 4", .friends)
                navRow(.sparkle, .ja, "Năm 2026 của bạn", "Xem tóm tắt cả năm", .wrapped)
                navRow(.download, .zh, "Học offline", "4 gói đã tải · 715 MB", .offline)
            }
        }
        .tnScreen()
        .task { await viewModel.load() }
    }

    private func navRow(_ i: TNIcon, _ t: TNTone, _ title: String, _ sub: String, _ r: Route) -> some View {
        Button { router.push(r) } label: { TNRow(title, subtitle: sub) { TNIconBox(i, tone: t) } }.buttonStyle(.plain)
    }
}

#Preview {
    NavigationStack { ProfileView(viewModel: UseCases.preview.makeProfileViewModel()) }
        .environment(Router())
}
