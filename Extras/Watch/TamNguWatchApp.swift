import SwiftUI
#if os(watchOS)
import WatchKit
#endif

/// Apple Watch: ôn thẻ nhanh 1 phút (mockup "Apple Watch")
@main
struct TamNguWatchApp: App {
    var body: some Scene {
        WindowGroup { WatchReviewView() }
    }
}

struct WatchCard: Identifiable { let id = UUID(); let word: String; let reading: String }

struct WatchReviewView: View {
    @State private var index = 2
    private let cards = [WatchCard(word: "本", reading: "ほん · sách"), WatchCard(word: "水", reading: "みず · nước"),
                         WatchCard(word: "駅", reading: "えき · nhà ga"), WatchCard(word: "猫", reading: "ねこ · con mèo")]
    private let total = 10

    var body: some View {
        VStack(spacing: 4) {
            HStack { Text("Ôn tập"); Spacer(); Text("\(index + 1)/\(total)") }
                .font(.system(size: 12, weight: .semibold)).foregroundStyle(Color(red: 0.76, green: 0.79, blue: 0.85))
            Text(cards[index % cards.count].word).font(.system(size: 54, weight: .bold))
            Text(cards[index % cards.count].reading).font(.system(size: 14)).foregroundStyle(.secondary)
            Spacer(minLength: 0)
            HStack(spacing: 6) {
                Button("Quên") { next() }
                    .tint(Color(red: 0.23, green: 0.11, blue: 0.09)).foregroundStyle(Color(red: 1, green: 0.61, blue: 0.52))
                Button("Nhớ") { next() }
                    .tint(Color(red: 0.18, green: 0.36, blue: 0.92))
            }
            .font(.system(size: 14, weight: .bold))
            .buttonStyle(.borderedProminent)
        }
        .padding(.horizontal, 4)
    }

    private func next() {
        WKInterfaceDeviceHaptic.play()
        index = (index + 1) % total
    }
}

enum WKInterfaceDeviceHaptic {
    static func play() {
        #if os(watchOS)
        WKInterfaceDevice.current().play(.click)
        #endif
    }
}

