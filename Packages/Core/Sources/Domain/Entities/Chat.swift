import Foundation

public struct ChatMessage: Identifiable, Hashable, Sendable {
    public enum Role: Sendable { case user, assistant, correction }
    public let id: UUID; public var role: Role; public var text: String; public var translation: String?
    public init(role: Role, text: String, translation: String? = nil) { self.id = UUID(); self.role = role; self.text = text; self.translation = translation }
}
