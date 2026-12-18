import SwiftUI
import PresentationKit

public struct EmptyVocabularyView: View {
    @Environment(Router.self) private var router
    @State private var q = ""
    public init() {}
    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Từ vựng").font(TNFont.ui(28, .bold))
            TNSearchField("Tìm bằng tiếng Việt, Anh, Nhật, Trung", text: $q)
            Spacer()
            TNEmptyState(.book, tone: .en, title: "Sổ từ còn trống",
                         message: "Chạm vào bất kỳ từ nào trong bài học, bài báo hay trò chơi để lưu vào đây.") {
                Button("Khám phá bộ từ") { router.push(.autoDecks) }.buttonStyle(TNPrimaryButtonStyle(height: 48)).frame(width: 200)
            }
            Spacer()
        }
        .padding(.horizontal, 20).padding(.top, 12)
        .tnScreen()
    }
}

#Preview {
    NavigationStack { EmptyVocabularyView() }
        .environment(Router())
}
