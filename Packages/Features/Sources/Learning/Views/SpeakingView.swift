import SwiftUI
import PresentationKit

public struct SpeakingView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: SpeakingViewModel
    public init(viewModel: SpeakingViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        VStack(spacing: 14) {
            TNHeader("Luyện phát âm", size: 16, icon: .close, bordered: false, onBack: { router.pop() }) { TNTag("Khách sạn · 2/5", tone: .en) }
            VStack(alignment: .leading, spacing: 8) {
                Text("Đọc to câu sau").font(TNFont.ui(13)).foregroundStyle(TNColor.ink3)
                (Text("Could I check in a little ").foregroundStyle(TNColor.successInk)
                 + Text("early").foregroundStyle(TNColor.highlightInk).underline(pattern: .solid, color: TNColor.warning)
                 + Text("?").foregroundStyle(TNColor.successInk))
                    .font(TNFont.ui(25, .semibold))
                Text("Tôi có thể nhận phòng sớm một chút không?").font(TNFont.ui(14)).foregroundStyle(TNColor.ink3)
            }
            .tnCard(padding: 20, radius: TNRadius.hero)
            HStack(spacing: 18) {
                TNRing(Double(viewModel.score.overall) / 100, color: TNColor.success, size: 84, lineWidth: 8) {
                    VStack(spacing: 0) { Text("\(viewModel.score.overall)").font(TNFont.ui(24, .bold)); Text("/100").font(TNFont.ui(11)).foregroundStyle(TNColor.ink3) }
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Phát âm tốt!").font(TNFont.ui(16, .bold)).foregroundStyle(TNColor.successInk)
                    metric("Chính xác", viewModel.score.accuracy); metric("Trôi chảy", viewModel.score.fluency); metric("Ngữ điệu", viewModel.score.intonation)
                }
            }
            .tnCard(vertical: 18, horizontal: 20, radius: TNRadius.hero)
            if let w = viewModel.score.weakWord, let tip = viewModel.score.tip {
                HStack(alignment: .top, spacing: 12) {
                    TNIconBox(.bulb, tone: .streak, radius: 12)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(w) /ˈɝː.li/").font(TNFont.ui(15, .bold))
                        Text(tip).font(TNFont.ui(13))
                        Button { Task { await viewModel.playSlow(w) } } label: {
                            TNIconLabel("Nghe mẫu chậm", icon: .play).font(TNFont.ui(13, .semibold)).foregroundStyle(TNColor.highlightInk)
                                .padding(.horizontal, 12).frame(height: 36).background(TNColor.surface, in: RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(.plain).padding(.top, 4)
                    }
                    .foregroundStyle(TNColor.tipInk)
                }
                .tnCard(TNColor.tipTint, padding: 16)
            }
            Spacer()
            Waveform(active: viewModel.recording).frame(height: 44)
            HStack {
                TNCircleButton(.undo, label: "Nghe lại bản ghi của bạn", size: 52) {}
                Spacer()
                Button { Task { await viewModel.toggleRecording() } } label: {
                    Image(.mic).font(.system(size: 30, weight: .semibold)).foregroundStyle(.white)
                        .frame(width: 80, height: 80).background(TNColor.en, in: Circle())
                        .overlay(Circle().stroke(TNColor.enGlow, lineWidth: 8).padding(-8))
                }
                .buttonStyle(.plain).accessibilityLabel(viewModel.recording ? "Dừng ghi âm" : "Ghi âm")
                Spacer()
                Button { router.push(.progress) } label: {
                    Image(systemName: "arrow.right").font(.system(size: 20, weight: .semibold)).foregroundStyle(TNColor.onInverse)
                        .frame(width: 52, height: 52).background(TNColor.inverse, in: Circle())
                }
                .buttonStyle(.plain).accessibilityLabel("Câu tiếp theo")
            }
            .padding(.horizontal, 12)
            Text("Nhấn giữ để nói lại").font(TNFont.ui(13)).foregroundStyle(TNColor.ink3)
        }
        .padding(.horizontal, 24).padding(.bottom, 8)
        .tnScreen()
    }

    private func metric(_ l: String, _ v: Int) -> some View {
        HStack(spacing: 8) {
            Text(l).font(TNFont.ui(12)).foregroundStyle(TNColor.ink2).frame(width: 74, alignment: .leading)
            TNProgressBar(Double(v) / 100, color: TNColor.ink)
            Text("\(v)").font(TNFont.ui(12, .bold)).frame(width: 22, alignment: .trailing)
        }
    }
}

#Preview {
    NavigationStack { SpeakingView(viewModel: UseCases.preview.makeSpeakingViewModel()) }
        .environment(Router())
}
