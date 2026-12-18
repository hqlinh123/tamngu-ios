import Foundation
import Domain

/// Trạng thái tải dữ liệu chung cho mọi ViewModel
public enum ViewState: Equatable {
    case idle
    case loading
    case loaded
    case empty
    case failed(String)

    public var isLoading: Bool { self == .loading }
    public var errorMessage: String? { if case .failed(let m) = self { return m }; return nil }
}

/// Đổi lỗi kỹ thuật/nghiệp vụ sang câu tiếng Việt cho người dùng
public enum ErrorMessage {
    public static func from(_ error: Error) -> String {
        switch error {
        case DomainError.invalidEmail: return "Email chưa đúng định dạng."
        case DomainError.weakPassword: return "Mật khẩu cần ít nhất 8 ký tự."
        case DomainError.emptyField(let name): return "Vui lòng nhập \(name.lowercased())."
        case DomainError.termsNotAccepted: return "Bạn cần đồng ý với điều khoản sử dụng."
        case DomainError.invalidCode: return "Mã xác nhận gồm 6 chữ số."
        case DomainError.aiLimitReached: return "Bạn đã dùng hết lượt AI miễn phí hôm nay."
        case DomainError.notFound: return "Không tìm thấy nội dung."
        case DomainError.offline: return "Không có kết nối mạng."
        case DomainError.unauthorized: return "Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại."
        case DomainError.server: return "Máy chủ đang bận, vui lòng thử lại sau."
        case DomainError.message(let text): return text
        case DomainError.conflict: return "Dữ liệu vừa thay đổi ở thiết bị khác, vui lòng thử lại."
        case SpeechRecognitionError.noMicrophone: return "Không dùng được micro. Simulator không có micro — hãy thử trên iPhone, hoặc kết thúc cuộc gọi đang dùng micro."
        case SpeechRecognitionError.unavailable: return "Nhận dạng giọng nói cho ngôn ngữ này chưa sẵn sàng. Kiểm tra mạng rồi thử lại."
        case SpeechRecognitionError.notAuthorized: return "Cần quyền micro và nhận dạng giọng nói. Bật trong Cài đặt › Tam Ngữ."
        case DomainError.signInRequired: return "Bạn cần đăng nhập tài khoản Tam Ngữ để dùng tính năng này."
        default: return "Có lỗi, vui lòng thử lại."
        }
    }
}
