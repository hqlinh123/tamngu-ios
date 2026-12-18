import Foundation
import Observation
import PresentationKit

/// Kết quả gửi tin nhắn cho AI — View dựa vào đây để mở sheet "Hết lượt AI"
public enum AIChatResult: Equatable { case sent, limitReached, failed, ignored }
