import Foundation

/// Tầng Domain chỉ khai báo "cần gì"; tầng Data hiện thực (API thật hoặc dữ liệu mẫu).
public protocol TutorRepository: Sendable {
    func tutors(language: Language?) async throws -> [Tutor]
    func tutor(id: String) async throws -> Tutor
    func slots(tutorID: String, day: Date) async throws -> [(time: String, available: Bool)]
    /// Tạo đơn thanh toán buổi học 1-1 (ngoài Apple — mục 3.1.3(d)); trả về URL mở ví
    func createBookingPayment(tutorID: String, day: Date, time: String, method: LocalPaymentMethod) async throws -> URL
}
