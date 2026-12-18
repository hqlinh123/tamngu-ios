import Foundation
import Observation
import PresentationKit

/// Đặt buổi học 1-1 và thanh toán qua ví Việt Nam (ngoài Apple, mục 3.1.3(d))
@MainActor @Observable
public final class TutorBookingViewModel {
    public let tutorID: String
    public let days = [("T5", "17"), ("T6", "18"), ("T7", "19"), ("CN", "20"), ("T2", "21")]
    public var day = 0
    public var slot = "19:00"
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
    }

    public func load() async {
        if let t = try? await getTutors.tutor(id: tutorID) { tutor = t }
        slots = (try? await getSlots.execute(tutorID: tutorID, day: .now)) ?? []
    }

    /// Trả về URL mở app ví để View gọi openURL
    public func pay() async -> URL? {
        guard let selected = slots.first(where: { $0.time == slot }) else { return nil }
        paying = true; defer { paying = false }
        do { return try await book.execute(tutorID: tutorID, slot: selected, method: method) }
        catch { errorMessage = ErrorMessage.from(error); return nil }
    }
}
