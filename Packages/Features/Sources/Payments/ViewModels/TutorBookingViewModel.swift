import Foundation
import Observation
import PresentationKit

/// Đặt buổi học 1-1 và thanh toán qua ví Việt Nam (ngoài Apple, mục 3.1.3(d))
@MainActor @Observable
public final class TutorBookingViewModel {
    public let tutorID: String
    /// 7 ngày tới, tính theo giờ Việt Nam: (thứ, ngày)
    public let dates: [Date]
    public var day = 0 { didSet { if oldValue != day { Task { await loadSlots() } } } }
    public var slot: String?
    public var method: LocalPaymentMethod = .momo
    public private(set) var tutor: Tutor = .placeholder
    public private(set) var slots: [TimeSlot] = []
    public private(set) var paying = false
    public private(set) var errorMessage: String?

    private let getTutors: GetTutorsUseCase
    private let getSlots: GetTutorSlotsUseCase
    private let book: BookTutorSessionUseCase

    public init(tutorID: String, getTutors: GetTutorsUseCase, getSlots: GetTutorSlotsUseCase, book: BookTutorSessionUseCase) {
        self.tutorID = tutorID; self.getTutors = getTutors; self.getSlots = getSlots; self.book = book
        var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh")!
        let today = cal.startOfDay(for: .now)
        dates = (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: today) }
    }

    private static let vn: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Asia/Ho_Chi_Minh")!; return c }()

    /// Nhãn ô ngày: ("T5", "17")
    public func label(_ i: Int) -> (weekday: String, day: String) {
        let d = dates[i]
        let wd = Self.vn.component(.weekday, from: d) // 1 = Chủ Nhật
        return (wd == 1 ? "CN" : "T\(wd)", String(Self.vn.component(.day, from: d)))
    }

    /// "Thứ Năm 17/12 · 19:00"
    public var summary: String {
        let d = dates[day]
        let wd = Self.vn.component(.weekday, from: d)
        let names = ["Chủ Nhật", "Thứ Hai", "Thứ Ba", "Thứ Tư", "Thứ Năm", "Thứ Sáu", "Thứ Bảy"]
        return "\(names[wd - 1]) \(Self.vn.component(.day, from: d))/\(Self.vn.component(.month, from: d))" + (slot.map { " · \($0)" } ?? "")
    }

    public func loadSlots() async {
        slots = (try? await getSlots.execute(tutorID: tutorID, day: dates[day])) ?? []
        if let s = slot, !slots.contains(where: { $0.time == s && $0.available }) { slot = nil }
        if slot == nil { slot = slots.first(where: \.available)?.time }
    }

    public func load() async {
        if let t = try? await getTutors.tutor(id: tutorID) { tutor = t }
        await loadSlots()
    }

    /// Trả về URL mở app ví để View gọi openURL
    public func pay() async -> URL? {
        guard let selected = slots.first(where: { $0.time == slot && $0.available }) else { return nil }
        paying = true; errorMessage = nil; defer { paying = false }
        do { return try await book.execute(tutorID: tutorID, day: dates[day], slot: selected, method: method) }
        catch { errorMessage = ErrorMessage.from(error); return nil }
    }
}
