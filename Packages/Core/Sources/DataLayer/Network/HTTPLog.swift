import Foundation
import OSLog

/// Ghi log request/response khi phát triển (chỉ có trong bản Debug).
///
/// Bật/tắt bằng biến môi trường trong scheme (Edit Scheme ▸ Run ▸ Arguments):
/// - không đặt hoặc `TN_LOG_HTTP=1`: log method, URL, mã HTTP, thời gian, body (đã che mật khẩu, token)
/// - `TN_LOG_HTTP=verbose`: thêm header và lệnh `curl` để chạy lại request (kèm token thật — đừng gửi log này cho ai)
/// - `TN_LOG_HTTP=0`: tắt
///
/// Xem trong Xcode console, hoặc app Console trên Mac: lọc subsystem `vn.tamngu.TamNgu`, category `API`.
public enum HTTPLog {
    public enum Level: Equatable { case off, basic, verbose }

    static let logger = Logger(subsystem: "vn.tamngu.TamNgu", category: "API")
    static let maxBody = 4_000
    /// Trường JSON bị che khi ghi log
    static let secretKeys: Set<String> = ["password", "newPassword", "code", "accessToken", "signedTransaction", "image"]

    public static var level: Level {
        #if DEBUG
        switch ProcessInfo.processInfo.environment["TN_LOG_HTTP"] {
        case "0", "off": return .off
        case "verbose", "2": return .verbose
        default: return .basic
        }
        #else
        return .off
        #endif
    }

    static func request(_ req: URLRequest, id: String, level: Level) -> String {
        var lines = ["→ [\(id)] \(req.httpMethod ?? "GET") \(req.url?.absoluteString ?? "?")"]
        if level == .verbose {
            for (k, v) in (req.allHTTPHeaderFields ?? [:]).sorted(by: { $0.key < $1.key }) { lines.append("   \(k): \(v)") }
        }
        if let body = req.httpBody, !body.isEmpty { lines.append("   " + bodyText(body)) }
        if level == .verbose { lines.append("   " + curl(req)) }
        return lines.joined(separator: "\n")
    }

    static func response(_ data: Data, status: Int, id: String, ms: Int) -> String {
        let mark = (200..<300).contains(status) ? "✓" : "✗"
        return "← [\(id)] \(mark) \(status) · \(ms) ms · \(ByteCountFormatter.string(fromByteCount: Int64(data.count), countStyle: .file))"
            + (data.isEmpty ? "" : "\n   " + bodyText(data))
    }

    /// JSON được che trường bí mật và cắt bớt; dữ liệu khác chỉ ghi kích thước
    static func bodyText(_ data: Data) -> String {
        guard let obj = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) else {
            return String(data: data, encoding: .utf8).map { String($0.prefix(maxBody)) } ?? "<\(data.count) bytes>"
        }
        let clean = redact(obj)
        guard let out = try? JSONSerialization.data(withJSONObject: clean, options: [.sortedKeys, .fragmentsAllowed, .withoutEscapingSlashes]),
              let text = String(data: out, encoding: .utf8) else { return "<\(data.count) bytes>" }
        return text.count > maxBody ? String(text.prefix(maxBody)) + "… (\(text.count) ký tự)" : text
    }

    static func redact(_ value: Any) -> Any {
        if let dict = value as? [String: Any] {
            return Dictionary(uniqueKeysWithValues: dict.map { k, v in (k, secretKeys.contains(k) ? "***" : redact(v)) })
        }
        if let list = value as? [Any] { return list.map(redact) }
        return value
    }

    /// Lệnh curl để chạy lại request từ Terminal
    static func curl(_ req: URLRequest) -> String {
        var parts = ["curl -sS -X \(req.httpMethod ?? "GET")"]
        for (k, v) in (req.allHTTPHeaderFields ?? [:]).sorted(by: { $0.key < $1.key }) { parts.append("-H '\(k): \(v)'") }
        if let body = req.httpBody, let s = String(data: body, encoding: .utf8) { parts.append("--data '\(s.replacingOccurrences(of: "'", with: "'\\''"))'") }
        parts.append("'\(req.url?.absoluteString ?? "")'")
        return parts.joined(separator: " ")
    }

    /// Bọc một hàm gửi HTTP để ghi log
    public static func wrap(_ fetch: @escaping HTTPFetch, level: @escaping @Sendable () -> Level = { HTTPLog.level }) -> HTTPFetch {
        { req in
            let lv = level()
            guard lv != .off else { return try await fetch(req) }
            let id = String(UUID().uuidString.prefix(4))
            logger.debug("\(request(req, id: id, level: lv), privacy: .public)")
            let start = Date()
            do {
                let (data, status) = try await fetch(req)
                logger.debug("\(response(data, status: status, id: id, ms: Int(Date().timeIntervalSince(start) * 1000)), privacy: .public)")
                return (data, status)
            } catch {
                logger.error("← [\(id, privacy: .public)] ✗ lỗi mạng: \(error.localizedDescription, privacy: .public)")
                throw error
            }
        }
    }
}
