import SwiftUI
import PresentationKit

public struct HomeSkeletonView: View {
    public init() {}
    public var body: some View {
        TNScroll {
            HStack {
                VStack(alignment: .leading, spacing: 8) { TNSkeleton(width: 120, height: 12); TNSkeleton(width: 200, height: 24) }
                Spacer(); TNSkeleton(width: 44, height: 44, radius: 22)
            }
            TNSkeleton(height: 48, radius: 16)
            HStack(spacing: 16) {
                TNSkeleton(width: 68, height: 68, radius: 34)
                VStack(alignment: .leading, spacing: 8) { TNSkeleton(width: 140, height: 14); TNSkeleton(width: 190, height: 12); TNSkeleton(height: 26) }
            }
            .tnCard(padding: 16)
            VStack(alignment: .leading, spacing: 12) {
                TNSkeleton(width: 110, height: 12); TNSkeleton(width: 220, height: 24); TNSkeleton(width: 150, height: 14)
                TNSkeleton(height: 8, radius: 4); TNSkeleton(height: 48, radius: 14)
            }
            .tnCard(padding: 20, radius: TNRadius.hero)
            HStack(spacing: 12) {
                ForEach(0..<2, id: \.self) { _ in
                    VStack(alignment: .leading, spacing: 10) { TNSkeleton(width: 40, height: 40, radius: 12); TNSkeleton(width: 80, height: 20); TNSkeleton(width: 120, height: 12) }
                        .tnCard(padding: 16)
                }
            }
        }
        .tnScreen()
        .accessibilityElement().accessibilityLabel("Đang tải trang chủ")
    }
}

#Preview {
    NavigationStack { HomeSkeletonView() }
        .environment(Router())
}
