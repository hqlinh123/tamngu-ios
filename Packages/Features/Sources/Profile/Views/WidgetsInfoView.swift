import SwiftUI
import PresentationKit

public struct WidgetsInfoView: View {
    @Environment(Router.self) private var router
    public init() {}
    public var body: some View {
        TNScroll {
            TNHeader("Widget & Siri", onBack: { router.pop() })
            TNSectionTitle("Widget màn hình chính")
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("TỪ CỦA NGÀY").font(TNFont.ui(11, .bold)).foregroundStyle(TNColor.jaInk)
                    Text("駅").font(TNFont.jp(46)).padding(.top, 6)
                    Text("えき · nhà ga").font(TNFont.ui(13, .semibold))
                    Spacer()
                    Text("station · 车站").font(TNFont.ui(11)).foregroundStyle(TNColor.ink3)
                }
                .frame(maxWidth: .infinity, minHeight: 160, alignment: .leading).padding(14)
                .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 24)).overlay(RoundedRectangle(cornerRadius: 24).stroke(TNColor.line))
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 4) { Image(.flame); Text("12 ngày") }.font(TNFont.ui(13, .bold))
                    Text("24 thẻ").font(TNFont.ui(30, .bold))
                    Text("cần ôn hôm nay").font(TNFont.ui(12))
                    Spacer()
                    TNProgressBar(0.75, color: .white, track: .white.opacity(0.3))
                    Text("15/20 phút").font(TNFont.ui(11, .semibold))
                }
                .foregroundStyle(.white).frame(maxWidth: .infinity, minHeight: 160, alignment: .leading).padding(14)
                .background(TNColor.en, in: RoundedRectangle(cornerRadius: 24))
            }
            TNSectionTitle("Live Activity")
            HStack(spacing: 12) {
                TNLogo(size: 38)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Đang học · Bài 3").font(TNFont.ui(14, .bold))
                    TNProgressBar(0.62, color: TNColor.en, track: Color(hex: 0x3A3E47), height: 5)
                }
                Text("12:40").font(TNFont.ui(20, .bold)).monospacedDigit()
            }
            .foregroundStyle(TNColor.onInverse).padding(.horizontal, 16).padding(.vertical, 12)
            .background(TNColor.inverse, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            TNSectionTitle("Siri & Phím tắt")
            TNGroup {
                ForEach(["Ôn 10 từ tiếng Nhật", "Từ hôm nay là gì?", "Bắt đầu luyện nói"], id: \.self) { p in
                    TNRow("“\(p)”", leading: { TNIconBox(.mic, tone: .neutral, size: 34) }, trailing: {
                        Image(.plus).font(.system(size: 14, weight: .bold)).foregroundStyle(TNColor.enInk).frame(width: 34, height: 34).background(TNColor.enTint, in: Circle())
                    })
                }
            }
        }
        .tnScreen()
    }
}

#Preview {
    NavigationStack { WidgetsInfoView() }
        .environment(Router())
}
