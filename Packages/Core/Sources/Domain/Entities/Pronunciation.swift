import Foundation

public struct PronunciationScore: Hashable, Sendable {
    public var overall: Int; public var accuracy: Int; public var fluency: Int; public var intonation: Int
    public var weakWord: String?; public var tip: String?
    public init(overall: Int, accuracy: Int, fluency: Int, intonation: Int, weakWord: String? = nil, tip: String? = nil) {
        self.overall = overall; self.accuracy = accuracy; self.fluency = fluency; self.intonation = intonation; self.weakWord = weakWord; self.tip = tip
    }
}
