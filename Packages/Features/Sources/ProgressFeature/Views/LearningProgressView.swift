import SwiftUI
import Charts
import PresentationKit

public struct LearningProgressView: View {
    @State private var viewModel: ProgressViewModel
    public init(viewModel: ProgressViewModel) { _viewModel = State(initialValue: viewModel) }

    public var body: some View {
        TNScroll {
            HStack {
                Text("Tiến độ").font(TNFont.ui(28, .bold))
                Spacer()
                TNSegmented(ProgressViewModel.Range.allCases, selection: $viewModel.range, height: 38) { $0.rawValue }.frame(width: 140)
            }
            HStack(spacing: 10) {
                TNStatTile("\(viewModel.totalMinutes)", "phút tuần này")
                TNStatTile("\(viewModel.user.streakDays)", "ngày liên tiếp", color: TNColor.streakInk)
                TNStatTile("\(viewModel.user.masteredWords)", "từ đã thuộc")
            }
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Thời gian học").font(TNFont.ui(15, .semibold)); Spacer()
                    Text("Mục tiêu \(viewModel.user.dailyGoalMinutes) phút/ngày").font(TNFont.ui(12)).foregroundStyle(TNColor.ink3)
                }
                // Một chuỗi số liệu, một trục — vạch đứt là mục tiêu ngày
                Chart {
                    ForEach(viewModel.days.indices.filter { $0 < viewModel.minutes.count }, id: \.self) { i in
                        BarMark(x: .value("Ngày", viewModel.days[i]), y: .value("Phút", max(viewModel.minutes[i], 1)), width: .ratio(0.7))
                            .foregroundStyle(viewModel.minutes[i] == 0 ? TNColor.track : TNColor.en)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                    RuleMark(y: .value("Mục tiêu", viewModel.user.dailyGoalMinutes))
                        .foregroundStyle(TNColor.disabled).lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                }
                .chartYAxis(.hidden)
                .chartXAxis {
                    AxisMarks { v in
                        AxisValueLabel {
                            if let d = v.as(String.self) {
                                Text(d).font(TNFont.ui(11, d == viewModel.days[viewModel.today] ? .bold : .regular)).foregroundStyle(d == viewModel.days[viewModel.today] ? TNColor.ink : TNColor.ink3)
                            }
                        }
                    }
                }
                .frame(height: 130)
                .accessibilityLabel("Biểu đồ phút học mỗi ngày trong tuần")
            }
            .tnCard(padding: 16)
            TNSectionTitle("Theo ngôn ngữ")
            VStack(spacing: 10) {
                ForEach(viewModel.languages) { p in
                    HStack(spacing: 12) {
                        TNIconBox(text: p.language.glyph, font: TNFont.script(p.language.script, p.language == .english ? 18 : 20), tone: p.language.tone, size: 44, radius: 14, solid: true)
                        VStack(alignment: .leading, spacing: 6) {
                            HStack { Text(p.language.vietnameseName).font(TNFont.ui(14, .bold)); Spacer(); Text(p.label).font(TNFont.ui(14)).foregroundStyle(TNColor.ink2) }
                            TNProgressBar(p.value, color: p.language.tone.solid)
                        }
                    }
                    .tnCard(padding: 14, radius: 18)
                }
            }
        }
        .tnScreen()
        .task { await viewModel.load() }
    }
}

#Preview {
    NavigationStack { LearningProgressView(viewModel: UseCases.preview.makeProgressViewModel()) }
        .environment(Router())
}
