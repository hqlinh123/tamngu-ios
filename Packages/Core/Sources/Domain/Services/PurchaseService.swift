import Foundation

public protocol PurchaseService: Sendable {
    func plans() async throws -> [PremiumPlan]
    func purchase(planID: String) async throws -> PurchaseOutcome
    func restore() async throws
    func hasActivePremium() async -> Bool
}
