import XCTest
@testable import DataLayer

final class HTTPLogTests: XCTestCase {
    func request() -> URLRequest {
        var r = URLRequest(url: URL(string: "https://api.test/v1/auth/sign-in")!)
        r.httpMethod = "POST"
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.setValue("Bearer tok123", forHTTPHeaderField: "Authorization")
        r.httpBody = Data(#"{"email":"linh@example.com","password":"matkhau123"}"#.utf8)
        return r
    }

    func testBasicLogHidesSecrets() {
        let text = HTTPLog.request(request(), id: "ab12", level: .basic)
        XCTAssertTrue(text.contains("POST https://api.test/v1/auth/sign-in"))
        XCTAssertTrue(text.contains(#""email":"linh@example.com""#))
        XCTAssertTrue(text.contains(#""password":"***""#))
        XCTAssertFalse(text.contains("matkhau123"))
        XCTAssertFalse(text.contains("tok123"))
    }

    func testVerboseAddsHeadersAndCurl() {
        let text = HTTPLog.request(request(), id: "ab12", level: .verbose)
        XCTAssertTrue(text.contains("Authorization: Bearer tok123"))
        XCTAssertTrue(text.contains("curl -sS -X POST"))
    }

    func testResponseRedactsNestedTokenAndTruncates() {
        let body = Data(#"{"accessToken":"secret","user":{"name":"Linh"}}"#.utf8)
        let text = HTTPLog.response(body, status: 200, id: "ab12", ms: 42)
        XCTAssertTrue(text.contains("✓ 200 · 42 ms"))
        XCTAssertTrue(text.contains(#""accessToken":"***""#))
        XCTAssertFalse(text.contains("secret"))
        let big = Data(("[" + Array(repeating: "1", count: 3000).joined(separator: ",") + "]").utf8)
        XCTAssertTrue(HTTPLog.bodyText(big).contains("…"))
    }

    func testWrapPassesThroughAndLogsErrors() async throws {
        let ok = HTTPLog.wrap({ _ in (Data("{}".utf8), 201) }, level: { .basic })
        let (_, status) = try await ok(request())
        XCTAssertEqual(status, 201)
        let failing = HTTPLog.wrap({ _ in throw URLError(.timedOut) }, level: { .basic })
        do { _ = try await failing(request()); XCTFail() } catch { XCTAssertEqual((error as? URLError)?.code, .timedOut) }
    }
}
