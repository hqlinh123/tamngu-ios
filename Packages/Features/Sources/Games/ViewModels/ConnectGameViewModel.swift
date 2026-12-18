import Foundation
import Observation
import PresentationKit

/// Nối dây tam ngữ: nối một từ Anh → Nhật → Trung cùng nghĩa
@MainActor @Observable
public final class ConnectGameViewModel {
    public let en = ["book", "train", "friend", "eat", "water"]
    public let jp = ["水", "友達", "本", "電車", "食べる"]
    public let zh = ["火车", "吃", "书", "水", "朋友"]
    /// Các cặp đã nối: (cột, hàng trái) → hàng phải
    public private(set) var links: [(col: Int, from: Int, to: Int, done: Bool)] = [(0, 0, 2, true), (1, 2, 2, true), (0, 1, 3, true), (1, 3, 0, true), (0, 3, 4, false)]
    public private(set) var doneEN: Set<Int> = [0, 1]
    public private(set) var doneJP: Set<Int> = [2, 3]
    public private(set) var doneZH: Set<Int> = [0, 2]
}
