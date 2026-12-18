import Foundation

// MARK: - Gia sư & thanh toán

public struct Tutor: Identifiable, Hashable, Sendable {
    public let id: String; public var name: String; public var initial: String; public var language: Language
    public var headline: String; public var tags: [String]; public var rating: Double; public var priceLabel: String
    public init(id: String, name: String, initial: String, language: Language, headline: String, tags: [String], rating: Double, priceLabel: String) {
        self.id = id; self.name = name; self.initial = initial; self.language = language; self.headline = headline; self.tags = tags; self.rating = rating; self.priceLabel = priceLabel
    }
}

public enum LocalPaymentMethod: String, CaseIterable, Sendable {
    case momo = "Ví MoMo", zaloPay = "ZaloPay", vnpayQR = "VNPay QR", card = "Thẻ ATM / Visa / Mastercard"
    public var detail: String {
        switch self {
        case .momo: return "Xác nhận trong app MoMo"
        case .zaloPay: return "Xác nhận trong app ZaloPay"
        case .vnpayQR: return "Quét bằng app ngân hàng"
        case .card: return "Thẻ nội địa và quốc tế"
        }
    }
}

public struct PaymentRecord: Identifiable, Hashable, Sendable {
    public let id: String; public var title: String; public var detail: String; public var amount: String
    public init(id: String, title: String, detail: String, amount: String) { self.id = id; self.title = title; self.detail = detail; self.amount = amount }
}
