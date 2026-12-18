import SwiftUI
import PresentationKit

public struct ShadowingView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: ShadowingViewModel
    public init(viewModel: ShadowingViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            ExerciseProgressHeader(value: 0.3, label: "3/10", color: TNColor.en) { router.popToRoot() }
            TNTag("NÓI THEO NGƯỜI BẢN XỨ", tone: .en)
            ZStack(alignment: .bottomLeading) {
                RoundedRectangle(cornerRadius: 22, style: .continuous).fill(TNColor.enTint)
                Text("E").font(TNFont.ui(36, .bold)).foregroundStyle(.white).frame(width: 96, height: 96)
                    .background(TNColor.en, in: Circle())
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).padding(.top, 34).accessibilityHidden(true)
                HStack {
                    Text("Emma · lễ tân khách sạn").font(TNFont.ui(12, .semibold)).padding(.horizontal, 10).padding(.vertical, 4)
                        .background(TNColor.surface, in: RoundedRectangle(cornerRadius: 8))
                    Spacer()
                    TNCircleButton(.pause, label: "Tạm dừng", bordered: false, size: 40) {}.background(TNColor.surface, in: Circle())
                }
                .padding(14)
            }
            .frame(height: 200)
            TNFlowLayout(spacing: 6) {
                ForEach(viewModel.words.indices, id: \.self) { i in
                    Text(viewModel.words[i]).font(TNFont.ui(26, .bold))
                        .foregroundStyle(i < viewModel.currentWord ? TNColor.ink : (i == viewModel.currentWord ? TNColor.highlightInk : TNColor.disabled))
                        .padding(.horizontal, i == viewModel.currentWord ? 4 : 0)
                        .background(i == viewModel.currentWord ? TNColor.highlight : .clear, in: RoundedRectangle(cornerRadius: 6))
                }
            }
            Text("Tôi có thể nhận phòng sớm một chút không?").font(TNFont.ui(14)).foregroundStyle(TNColor.ink3)
            VStack(spacing: 10) {
                HStack { Text("Bản gốc").frame(width: 64, alignment: .leading); TNProgressBar(1, color: TNColor.en) }
                HStack { Text("Bạn").frame(width: 64, alignment: .leading); TNProgressBar(0.45, color: TNColor.warning) }
            }
            .font(TNFont.ui(13)).foregroundStyle(TNColor.ink2).tnCard()
            Spacer()
            HStack(spacing: 24) {
                TNCircleButton(.undo, label: "Nghe lại", size: 52) {}
                Image(.mic).font(.system(size: 30, weight: .semibold)).foregroundStyle(.white)
                    .frame(width: 80, height: 80).background(TNColor.ja, in: Circle())
                    .overlay(Circle().stroke(TNColor.jaTint, lineWidth: 8).padding(-8))
                    .accessibilityLabel("Đang ghi âm")
                Button { router.push(.lessonComplete) } label: {
                    Image(.chevron).font(.system(size: 20, weight: .semibold)).foregroundStyle(TNColor.onInverse)
                        .frame(width: 52, height: 52).background(TNColor.inverse, in: Circle())
                }
                .buttonStyle(.plain).accessibilityLabel("Câu tiếp")
            }
            .frame(maxWidth: .infinity)
            Text("Đang ghi âm · nói cùng lúc với Emma").font(TNFont.ui(12, .semibold)).foregroundStyle(TNColor.jaInk).frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 20).padding(.bottom, 8)
        .tnScreen()
        .task { await viewModel.startKaraoke() }
    }
}

#Preview {
    NavigationStack { ShadowingView(viewModel: UseCases.preview.makeShadowingViewModel()) }
        .environment(Router())
}
