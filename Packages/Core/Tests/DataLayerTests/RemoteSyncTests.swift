import XCTest
@testable import DataLayer
import Domain

/// Giả lập máy chủ: ghi lại yêu cầu, trả kết quả cho sẵn
final class FakeServer: @unchecked Sendable {
    private let lock = NSLock()
    private var _requests: [URLRequest] = []
    var requests: [URLRequest] { lock.withLock { _requests } }
    var respond: (URLRequest) throws -> (Data, Int)
    init(_ respond: @escaping (URLRequest) throws -> (Data, Int)) { self.respond = respond }
    var fetch: HTTPFetch {
        { [self] req in
            lock.withLock { _requests.append(req) }
            return try respond(req)
        }
    }
}

final class RemoteContentSourceTests: XCTestCase {
    var dir: URL!
    override func setUp() { dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString) }
    override func tearDown() { try? FileManager.default.removeItem(at: dir) }

    func bundled() async throws -> CourseContent { try await BundledContentSource().content() }

    func newer(_ c: CourseContent, by n: Int = 1) throws -> Data {
        var next = c; next.version = c.version + n
        next.articles = Array(c.articles.prefix(1))
        return try JSONEncoder().encode(next)
    }

    func testUsesBundledWhenOfflineAndNoCache() async throws {
        let server = FakeServer { _ in throw URLError(.notConnectedToInternet) }
        let source = RemoteContentSource(baseURL: URL(string: "https://x.test/v1")!, cacheURL: dir.appendingPathComponent("c.json"), fetch: server.fetch)
        let changed = await source.refresh()
        XCTAssertFalse(changed)
        let c = try await source.content()
        let b = try await bundled()
        XCTAssertEqual(c.version, b.version)
    }

    func testDownloadsNewerAndSendsSince() async throws {
        let b = try await bundled()
        let payload = try newer(b)
        let server = FakeServer { _ in (payload, 200) }
        let cache = dir.appendingPathComponent("c.json")
        let source = RemoteContentSource(baseURL: URL(string: "https://x.test/v1")!, cacheURL: cache, fetch: server.fetch)
        let changed = await source.refresh()
        XCTAssertTrue(changed)
        XCTAssertEqual(server.requests.first?.url?.absoluteString, "https://x.test/v1/content/latest?since=\(b.version)")
        let c = try await source.content()
        XCTAssertEqual(c.version, b.version + 1)
        XCTAssertEqual(c.articles.count, 1)

        // Lần mở app sau, không mạng: đọc lại bản đã tải
        let offline = RemoteContentSource(baseURL: URL(string: "https://x.test/v1")!, cacheURL: cache, fetch: FakeServer { _ in throw URLError(.timedOut) }.fetch)
        let again = try await offline.content()
        XCTAssertEqual(again.version, b.version + 1)
    }

    func test204KeepsCurrent() async throws {
        let server = FakeServer { _ in (Data(), 204) }
        let source = RemoteContentSource(baseURL: URL(string: "https://x.test/v1")!, cacheURL: dir.appendingPathComponent("c.json"), fetch: server.fetch)
        let changed = await source.refresh()
        XCTAssertFalse(changed)
    }

    func testRejectsBrokenRelease() async throws {
        let b = try await bundled()
        var broken = b; broken.version = b.version + 5
        broken.units[0].lessons[0].append("khong-ton-tai")
        let data = try JSONEncoder().encode(broken)
        let source = RemoteContentSource(baseURL: URL(string: "https://x.test/v1")!, cacheURL: dir.appendingPathComponent("c.json"), fetch: FakeServer { _ in (data, 200) }.fetch)
        let changed = await source.refresh()
        XCTAssertFalse(changed)
        let c = try await source.content()
        XCTAssertEqual(c.version, b.version)

        var empty = b; empty.version = b.version + 6; empty.entries = []
        XCTAssertFalse(RemoteContentSource.isValid(empty))
    }

    func testIgnoresOlderCacheThanBundle() async throws {
        let b = try await bundled()
        var old = b; old.version = b.version - 1; old.articles = []
        let cache = dir.appendingPathComponent("c.json")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try JSONEncoder().encode(old).write(to: cache)
        let source = RemoteContentSource(baseURL: URL(string: "https://x.test/v1")!, cacheURL: cache, fetch: FakeServer { _ in (Data(), 204) }.fetch)
        let c = try await source.content()
        XCTAssertEqual(c.version, b.version)
    }
}

final class RemoteEventReporterTests: XCTestCase {
    var dir: URL!
    override func setUp() { dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString) }
    override func tearDown() { try? FileManager.default.removeItem(at: dir) }

    func testQueuesAndFlushesBatch() async throws {
        let server = FakeServer { _ in (Data("{\"accepted\":2}".utf8), 202) }
        let r = RemoteEventReporter(baseURL: URL(string: "https://x.test/v1")!, deviceID: "device-12345", queueURL: dir.appendingPathComponent("q.json"), fetch: server.fetch)
        await r.track(.appOpen)
        await r.track(.lessonComplete, lessonID: "en.food.1", props: ["correct": "8"])
        var pending = await r.pendingCount
        XCTAssertEqual(pending, 2)
        await r.flush()
        pending = await r.pendingCount
        XCTAssertEqual(pending, 0)
        let req = try XCTUnwrap(server.requests.first)
        XCTAssertEqual(req.httpMethod, "POST")
        XCTAssertEqual(req.url?.absoluteString, "https://x.test/v1/events")
        let body = try XCTUnwrap(JSONSerialization.jsonObject(with: req.httpBody ?? Data()) as? [String: Any])
        XCTAssertEqual(body["deviceId"] as? String, "device-12345")
        let events = try XCTUnwrap(body["events"] as? [[String: Any]])
        XCTAssertEqual(events.map { $0["name"] as? String }, ["app_open", "lesson_complete"])
        XCTAssertEqual(events[1]["lessonId"] as? String, "en.food.1")
        XCTAssertNotNil(events[0]["at"] as? String)
    }

    func testKeepsQueueOnServerErrorAndSurvivesRestart() async throws {
        let q = dir.appendingPathComponent("q.json")
        let failing = RemoteEventReporter(baseURL: URL(string: "https://x.test/v1")!, deviceID: "device-12345", queueURL: q, fetch: FakeServer { _ in (Data(), 503) }.fetch)
        await failing.track(.lessonStart, lessonID: "ja.time.2")
        await failing.flush()
        var pending = await failing.pendingCount
        XCTAssertEqual(pending, 1)

        let server = FakeServer { _ in (Data(), 202) }
        let restarted = RemoteEventReporter(baseURL: URL(string: "https://x.test/v1")!, deviceID: "device-12345", queueURL: q, fetch: server.fetch)
        pending = await restarted.pendingCount
        XCTAssertEqual(pending, 1)
        await restarted.flush()
        pending = await restarted.pendingCount
        XCTAssertEqual(pending, 0)
    }

    func testLessonFlowReportsEvents() async throws {
        actor Recorder: EventReporter {
            var names: [String] = []
            func track(_ name: AppEvent, lessonID: String?, props: [String: String]) async { names.append("\(name.rawValue):\(lessonID ?? "")") }
        }
        let rec = Recorder()
        let repo = LocalRepository(content: BundledContentSource(), store: InMemoryProgressStore(), events: rec)
        let s = try await repo.session(lessonID: "en.greetings.1")
        _ = try await repo.complete(session: s, correct: s.exercises.count, minutes: 3)
        let names = await rec.names
        XCTAssertEqual(names, ["lesson_start:en.greetings.1", "lesson_complete:en.greetings.1"])
    }
}

final class BackendContractTests: XCTestCase {
    /// JSON giống hệt `ReleasesService.build()` của backend sinh ra (có khoá `audio`, `hanViet`, đoạn văn có `tokens: []`)
    func testDecodesBackendRelease() throws {
        let json = """
        {"version":7,
         "entries":[{"word":{"id":"water","vietnamese":"nước","english":"water","ipa":"/ˈwɔːtər/","japanese":"水","kana":"みず","romaji":"mizu",
           "chinese":"水","pinyin":"shuǐ","hanViet":"thuỷ","partOfSpeech":"danh từ","level":"A1",
           "examples":[{"text":"I drink water.","translation":"Tôi uống nước."}],"collocations":[],"mastery":"new",
           "audio":{"en":"/uploads/water-en.m4a"}},
           "sentences":{"en":{"text":"I drink water.","vietnamese":"Tôi uống nước.","tokens":["I","drink","water."]},
                        "ja":{"text":"水を飲みます。","reading":"みずをのみます。","vietnamese":"Tôi uống nước.","tokens":["水を","飲みます。"]}}}],
         "units":[{"id":"food","title":"Ăn uống","icon":"fork.knife","lessons":[["water"]]}],
         "articles":[{"id":"cafe","language":"en","title":"Cafe","vietnameseTitle":"Quán cà phê","level":"A2","minutes":2,"glyph":"A",
           "paragraphs":[{"text":"We sit outside.","vietnamese":"Chúng tôi ngồi ngoài.","tokens":[]}]}]}
        """
        let c = try JSONDecoder().decode(CourseContent.self, from: Data(json.utf8))
        XCTAssertEqual(c.version, 7)
        XCTAssertEqual(c.entries.first?.word.kana, "みず")
        XCTAssertEqual(c.entries.first?.sentences[.japanese]?.tokens.count, 2)
        XCTAssertTrue(RemoteContentSource.isValid(c))
        XCTAssertEqual(c.articles.first?.paragraphs.count, 1)
    }
}
