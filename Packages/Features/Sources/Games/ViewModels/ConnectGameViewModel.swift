import Foundation
import Observation
import PresentationKit

/// Nối dây tam ngữ: chạm một từ Anh, rồi từ Nhật cùng nghĩa, rồi từ Trung cùng nghĩa
@MainActor @Observable
public final class ConnectGameViewModel {
    public struct Cell: Hashable { public let wordID: String; public let text: String; public let reading: String? }
    public struct Link: Hashable { public let col: Int; public let from: Int; public let to: Int }
    public static let rows = 5, roundSeconds = 90

    /// 3 cột: Anh, Nhật, Trung — mỗi cột xáo thứ tự riêng
    public private(set) var columns: [[Cell]] = [[], [], []]
    public private(set) var links: [Link] = []
    /// Ô đang chọn (cột, hàng) — chờ nối sang cột kế tiếp
    public private(set) var selected: (col: Int, row: Int)?
    public private(set) var wrong: (col: Int, row: Int)?
    public private(set) var score = 0
    public private(set) var combo = 1
    public private(set) var seconds = roundSeconds
    public private(set) var state: ViewState = .idle

    private let words: GetGameWordsUseCase
    private let speak: SpeakTextUseCase
    private var lookup: [String: Word] = [:]
    public init(words: GetGameWordsUseCase, speak: SpeakTextUseCase) { self.words = words; self.speak = speak }

    public var completed: Int { links.filter { $0.col == 1 }.count }
    public var finished: Bool { state == .loaded && (completed == Self.rows || seconds == 0) }

    public func load() async {
        state = .loading
        do {
            let list = try await words.execute(count: Self.rows)
            guard list.count == Self.rows else { state = .empty; return }
            lookup = Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) })
            columns = Language.allCases.map { lang in
                list.map { w in let t = w.gameText(lang); return Cell(wordID: w.id, text: t.text, reading: t.reading) }.shuffled()
            }
            links = []; selected = nil; wrong = nil; score = 0; combo = 1; seconds = Self.roundSeconds
            state = .loaded
        } catch { state = .failed(ErrorMessage.from(error)) }
    }

    /// Ô đã nối vào dây (để tô màu)
    public func isLinked(col: Int, row: Int) -> Bool {
        links.contains { ($0.col == col && $0.from == row) || ($0.col == col - 1 && $0.to == row) }
    }
    public func isSelected(col: Int, row: Int) -> Bool { selected?.col == col && selected?.row == row }
    public func isWrong(col: Int, row: Int) -> Bool { wrong?.col == col && wrong?.row == row }

    public func tap(col: Int, row: Int) {
        guard !finished else { return }
        wrong = nil
        // Ô cột này đã có dây sang phải thì không chọn lại
        if links.contains(where: { $0.col == col && $0.from == row }) { return }
        guard let sel = selected, sel.col == col - 1 else {
            // Bắt đầu từ cột Anh, hoặc từ ô Nhật đã được nối từ cột Anh
            if col == 0 || (col == 1 && links.contains(where: { $0.col == 0 && $0.to == row })) { selected = (col, row) }
            return
        }
        if links.contains(where: { $0.col == col - 1 && $0.to == row }) { return }
        if columns[sel.col][sel.row].wordID == columns[col][row].wordID {
            links.append(Link(col: sel.col, from: sel.row, to: row))
            score += 50 * combo; combo += 1
            selected = col < 2 ? (col, row) : nil
        } else {
            combo = 1; wrong = (col, row)
        }
    }

    /// Đọc từ đang chọn bằng cả 3 thứ tiếng
    public func speakSelected() async {
        guard let sel = selected, let w = lookup[columns[sel.col][sel.row].wordID] else { return }
        for lang in Language.allCases { await speak.execute(w.surface(in: lang), language: lang) }
    }

    public func runTimer() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(1))
            if state == .loaded, !finished, seconds > 0 { seconds -= 1 }
        }
    }
}
