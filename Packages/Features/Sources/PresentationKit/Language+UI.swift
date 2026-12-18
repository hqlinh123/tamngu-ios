import SwiftUI
import Domain
import DesignSystem

public extension Language {
    /// Màu của từng ngôn ngữ trong mockup
    var tone: TNTone {
        switch self { case .english: return .en; case .japanese: return .ja; case .chinese: return .zh }
    }
    var script: TNFont.Script {
        switch self { case .english: return .latin; case .japanese: return .japanese; case .chinese: return .chinese }
    }
}
