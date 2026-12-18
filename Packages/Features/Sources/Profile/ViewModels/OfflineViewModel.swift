import Foundation
import Observation
import PresentationKit

/// Học offline: toàn bộ khoá học (từ, bài, bài đọc) đã nằm sẵn trên máy; app tự tải bản mới khi có mạng
@MainActor @Observable
public final class OfflineViewModel {
    public private(set) var info: OfflineContentInfo?
    private let getInfo: GetOfflineInfoUseCase
    public init(getInfo: GetOfflineInfoUseCase) { self.getInfo = getInfo }
    public func load() async { info = try? await getInfo.execute() }

    public var sizeLabel: String {
        guard let b = info?.bytes else { return "—" }
        return ByteCountFormatter.string(fromByteCount: Int64(b), countStyle: .file)
    }
}
