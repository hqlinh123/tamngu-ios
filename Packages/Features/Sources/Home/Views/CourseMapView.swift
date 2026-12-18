import SwiftUI
import PresentationKit

public struct CourseMapView: View {
    @Environment(Router.self) private var router
    @State private var viewModel: CourseMapViewModel
    private let offsets: [CGFloat] = [140, 70, 130, 210, 150]
    public init(viewModel: CourseMapViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScroll(spacing: 12) {
            HStack {
                Text("Lộ trình").font(TNFont.ui(24, .bold))
                Spacer()
                HStack(spacing: 6) { Circle().fill(TNColor.en).frame(width: 8, height: 8); Text("Tiếng Anh · A2").font(TNFont.ui(13, .semibold)) }
                    .padding(.horizontal, 12).frame(height: 36)
                    .background(TNColor.surface, in: Capsule()).overlay(Capsule().stroke(TNColor.lineStrong))
            }
            UnitBanner(unit: 4, title: "Du lịch", detail: "2 / 6 bài", locked: false)
            VStack(alignment: .leading, spacing: 16) {
                ForEach(Array(viewModel.lessons.enumerated()), id: \.element.id) { i, l in
                    HStack(spacing: 12) {
                        PathNode(lesson: l) { if l.state != .locked { router.push(.lessonByID(l.id)) } }
                        if l.state == .current {
                            Button("Bắt đầu · Bài \(l.index)") { router.push(.lessonByID(l.id)) }
                                .font(TNFont.ui(13, .bold)).foregroundStyle(TNColor.onInverse)
                                .padding(.horizontal, 12).padding(.vertical, 8)
                                .background(TNColor.inverse, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                    .padding(.leading, offsets[i % offsets.count] - 20)
                }
            }
            .padding(.vertical, 6)
            UnitBanner(unit: 5, title: "Công việc", detail: nil, locked: true)
        }
        .tnScreen()
        .task { await viewModel.load() }
    }
}

#Preview {
    NavigationStack { CourseMapView(viewModel: UseCases.preview.makeCourseMapViewModel()) }
        .environment(Router())
}
