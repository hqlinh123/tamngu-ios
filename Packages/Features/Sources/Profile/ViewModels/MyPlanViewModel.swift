import Foundation
import Observation
import PresentationKit

@MainActor @Observable
public final class MyPlanViewModel {
    public private(set) var records: [PaymentRecord] = []
    public private(set) var message: String?

    private let getHistory: GetPaymentHistoryUseCase
    private let purchase: PurchasePremiumUseCase
    public init(getHistory: GetPaymentHistoryUseCase, purchase: PurchasePremiumUseCase) {
        self.getHistory = getHistory; self.purchase = purchase
    }

    public func load() async { records = (try? await getHistory.execute()) ?? records }

    public func restore() async {
        do { try await purchase.restore(); message = "Đã khôi phục giao dịch." }
        catch { message = ErrorMessage.from(error) }
    }
}
