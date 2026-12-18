import Foundation

// Premium chỉ bán qua In-App Purchase. Học 1-1 với giáo viên thanh toán qua ví Việt Nam (3.1.3(d)).

public struct GetPremiumPlansUseCase: Sendable {
    public let purchases: PurchaseService
    public func execute() async throws -> [PremiumPlan] { try await purchases.plans() }
    public init(purchases: PurchaseService) { self.purchases = purchases }
}

public struct PurchasePremiumUseCase: Sendable {
    public let purchases: PurchaseService
    public func execute(planID: String) async throws -> PurchaseOutcome { try await purchases.purchase(planID: planID) }
    public func restore() async throws { try await purchases.restore() }
    public init(purchases: PurchaseService) { self.purchases = purchases }
}

public struct GetPaymentHistoryUseCase: Sendable {
    public let billing: BillingRepository
    public func execute() async throws -> [PaymentRecord] { try await billing.history() }
    public init(billing: BillingRepository) { self.billing = billing }
}

public struct GetTutorsUseCase: Sendable {
    public let tutors: TutorRepository
    public func execute(language: Language?) async throws -> [Tutor] { try await tutors.tutors(language: language) }
    public func tutor(id: String) async throws -> Tutor { try await tutors.tutor(id: id) }
    public init(tutors: TutorRepository) { self.tutors = tutors }
}

public struct TimeSlot: Identifiable, Hashable, Sendable {
    public var id: String { time }
    public var time: String
    public var available: Bool
    public init(time: String, available: Bool) { self.time = time; self.available = available }
}

public struct GetTutorSlotsUseCase: Sendable {
    public let tutors: TutorRepository
    public func execute(tutorID: String, day: Date) async throws -> [TimeSlot] {
        try await tutors.slots(tutorID: tutorID, day: day).map { TimeSlot(time: $0.time, available: $0.available) }
    }
    public init(tutors: TutorRepository) { self.tutors = tutors }
}

public struct BookTutorSessionUseCase: Sendable {
    public let tutors: TutorRepository
    /// Trả về URL mở app ví / trang thanh toán
    public func execute(tutorID: String, day: Date, slot: TimeSlot, method: LocalPaymentMethod) async throws -> URL {
        guard slot.available else { throw DomainError.notFound }
        return try await tutors.createBookingPayment(tutorID: tutorID, day: day, time: slot.time, method: method)
    }
    public init(tutors: TutorRepository) { self.tutors = tutors }
}

public struct GetPremiumCatalogUseCase: Sendable {
    public let billing: BillingRepository
    public func execute() async -> PremiumCatalog { await billing.catalog() }
    public init(billing: BillingRepository) { self.billing = billing }
}
