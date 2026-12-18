import Foundation

/// Gói Premium bán qua In-App Purchase (App Store Việt Nam: chỉ IAP trong app)
public struct PremiumPlan: Identifiable, Hashable, Sendable {
    public let id: String          // product id trong App Store Connect
    public var title: String
    public var note: String
    public var displayPrice: String
    public var isBestValue: Bool
    public init(id: String, title: String, note: String, displayPrice: String, isBestValue: Bool = false) {
        self.id = id; self.title = title; self.note = note; self.displayPrice = displayPrice; self.isBestValue = isBestValue
    }
}

public enum PurchaseOutcome: Sendable { case success, pending, cancelled }
