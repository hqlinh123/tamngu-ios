import Foundation
import Domain
import MockData

extension UseCases {
    /// UseCase chạy trên dữ liệu mẫu, dùng trong `#Preview` của các module tính năng.
    /// Module tính năng không cần biết tới MockData.
    public static var preview: UseCases { .mock }
}
