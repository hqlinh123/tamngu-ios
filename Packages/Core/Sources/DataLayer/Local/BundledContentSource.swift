import Foundation
import Domain

/// Đọc nội dung khoá học đóng gói sẵn trong app (Resources/course.json)
public actor BundledContentSource: ContentSource {
    private var cached: CourseContent?
    private let data: Data?

    /// - Parameter data: truyền dữ liệu JSON khác để test; mặc định đọc file trong bundle
    public init(data: Data? = nil) { self.data = data }

    public func content() async throws -> CourseContent {
        if let cached { return cached }
        let raw: Data
        if let data { raw = data } else {
            guard let url = Bundle.module.url(forResource: "course", withExtension: "json") else { throw DomainError.notFound }
            raw = try Data(contentsOf: url)
        }
        let value = try JSONDecoder().decode(CourseContent.self, from: raw)
        cached = value
        return value
    }
}
