import Foundation
import Observation
import PresentationKit

/// Một tình huống đóng vai: AI vào vai nhân vật, người học trò chuyện để hoàn thành mục tiêu
public struct RoleplayScenario: Identifiable, Hashable, Sendable {
    public let id: String; public let language: Language
    public let title: String; public let character: String; public let glyph: String; public let goal: String
    /// Câu mở đầu của nhân vật và nghĩa tiếng Việt
    public let opening: String; public let openingVi: String

    public static let all: [RoleplayScenario] = [
        .init(id: "en.cafe", language: .english, title: "Gọi đồ uống", character: "Emma · nhân viên quán cà phê", glyph: "E", goal: "Gọi một ly cà phê và hỏi giá",
              opening: "Hi there! What can I get for you today?", openingVi: "Chào bạn! Hôm nay bạn muốn dùng gì?"),
        .init(id: "en.hotel", language: .english, title: "Nhận phòng khách sạn", character: "Daniel · lễ tân khách sạn", glyph: "D", goal: "Nhận phòng và hỏi giờ ăn sáng",
              opening: "Good evening! Welcome to the Riverside Hotel. Do you have a reservation?", openingVi: "Chào buổi tối! Chào mừng đến khách sạn Riverside. Bạn đã đặt phòng chưa?"),
        .init(id: "en.directions", language: .english, title: "Hỏi đường", character: "Sam · người đi đường", glyph: "S", goal: "Hỏi đường tới ga tàu gần nhất",
              opening: "You look a little lost. Can I help you?", openingVi: "Trông bạn có vẻ lạc đường. Tôi giúp được gì không?"),
        .init(id: "ja.ramen", language: .japanese, title: "Quán ramen", character: "Kenji · chủ quán ramen", glyph: "健", goal: "Gọi một bát ramen và hỏi giá",
              opening: "いらっしゃいませ！ご注文は？", openingVi: "Xin mời! Quý khách gọi gì ạ?"),
        .init(id: "ja.konbini", language: .japanese, title: "Cửa hàng tiện lợi", character: "Yui · nhân viên konbini", glyph: "結", goal: "Mua cơm nắm và nhờ hâm nóng",
              opening: "いらっしゃいませ。お弁当、温めますか？", openingVi: "Xin chào quý khách. Có cần hâm nóng cơm hộp không ạ?"),
        .init(id: "ja.station", language: .japanese, title: "Hỏi đường ở ga", character: "Tanaka · nhân viên nhà ga", glyph: "田", goal: "Hỏi tàu đi Shinjuku ở sân ga nào",
              opening: "どうしましたか？", openingVi: "Anh/chị cần giúp gì ạ?"),
        .init(id: "zh.market", language: .chinese, title: "Đi chợ", character: "Lý · người bán hoa quả", glyph: "李", goal: "Mua 1 cân táo và mặc cả giá",
              opening: "你好！今天的苹果很新鲜，要来一点吗？", openingVi: "Chào bạn! Táo hôm nay rất tươi, lấy một ít không?"),
        .init(id: "zh.taxi", language: .chinese, title: "Đi taxi", character: "Vương · tài xế taxi", glyph: "王", goal: "Nói điểm đến và hỏi mất bao lâu",
              opening: "你好，去哪儿？", openingVi: "Chào bạn, đi đâu?"),
        .init(id: "zh.restaurant", language: .chinese, title: "Nhà hàng", character: "Trương · phục vụ nhà hàng", glyph: "张", goal: "Gọi món và xin hoá đơn",
              opening: "欢迎光临！几位？", openingVi: "Xin mời vào! Mấy người ạ?"),
    ]
}

/// AI đóng vai — hội thoại bằng ngôn ngữ đang học, AI sửa lỗi bằng tiếng Việt
@MainActor @Observable
public final class RoleplayViewModel {
    public var input = ""
    public private(set) var scenario: RoleplayScenario
    public private(set) var messages: [ChatMessage]
    public private(set) var sending = false
    public private(set) var errorMessage: String?
    /// Lỗi vì chưa đăng nhập → hiện nút Đăng nhập
    public private(set) var needsSignIn = false

    private let sendMessage: SendRoleplayMessageUseCase
    private let getProfile: GetProfileUseCase
    public init(sendMessage: SendRoleplayMessageUseCase, getProfile: GetProfileUseCase) {
        self.sendMessage = sendMessage; self.getProfile = getProfile
        let first = RoleplayScenario.all[0]
        scenario = first
        messages = [ChatMessage(role: .assistant, text: first.opening, translation: first.openingVi)]
    }

    public var scenarios: [RoleplayScenario] { RoleplayScenario.all.filter { $0.language == scenario.language } }

    /// Chọn tình huống theo ngôn ngữ người học đang học
    public func load() async {
        guard messages.count <= 1, let lang = try? await getProfile.execute().languages.first,
              let s = RoleplayScenario.all.first(where: { $0.language == lang }) else { return }
        choose(s)
    }

    public func choose(_ s: RoleplayScenario) {
        scenario = s; errorMessage = nil; needsSignIn = false; input = ""
        messages = [ChatMessage(role: .assistant, text: s.opening, translation: s.openingVi)]
    }

    public func send(_ text: String) async -> AIChatResult {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !sending else { return .ignored }
        let history = messages + [ChatMessage(role: .user, text: text)]
        sending = true; errorMessage = nil; needsSignIn = false; defer { sending = false }
        do {
            let reply = try await sendMessage.execute(history: history, language: scenario.language, scenario: "\(scenario.title). Nhân vật: \(scenario.character). Mục tiêu của người học: \(scenario.goal)")
            messages = history + reply
            input = ""
            return .sent
        } catch DomainError.signInRequired {
            needsSignIn = true
            errorMessage = ErrorMessage.from(DomainError.signInRequired)
            return .failed
        } catch DomainError.aiLimitReached {
            return .limitReached
        } catch {
            errorMessage = ErrorMessage.from(error)
            return .failed
        }
    }
}
