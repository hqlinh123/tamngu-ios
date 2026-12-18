import XCTest
@testable import DataLayer
import Domain

/// Máy chủ giả giữ tiến độ như backend thật (phiên bản + 409)
final class FakeBackend: @unchecked Sendable {
    let lock = NSLock()
    var version = 0
    var progress: Data?
    var puts = 0
    var log: [String] = []
    var signInStatus = 200
    var forceConflictOnce = false

    func account(_ v: Int) -> String {
        #"{"id":"u1","name":"Linh","email":"linh@example.com","createdAt":"2026-01-02T03:04:05.678Z","isPremium":true,"premiumUntil":"2027-01-01T00:00:00.000Z","premiumProductId":"vn.tamngu.premium.yearly","streakDays":2,"masteredWords":1,"totalXp":10,"dailyGoalMinutes":30,"languages":["ja","en"],"referralCode":"REF123","progressVersion":\#(v)}"#
    }

    var fetch: HTTPFetch {
        { [self] req in
            lock.lock(); defer { lock.unlock() }
            let path = req.url!.path, method = req.httpMethod ?? "GET"
            log.append("\(method) \(path)")
            switch (method, path) {
            case ("POST", "/v1/auth/sign-in"):
                if signInStatus != 200 { return (Data(#"{"message":"Email hoặc mật khẩu không đúng"}"#.utf8), signInStatus) }
                return (Data(#"{"accessToken":"tok","user":\#(account(version))}"#.utf8), 200)
            case ("GET", "/v1/me/progress"):
                XCTAssertEqual(req.value(forHTTPHeaderField: "Authorization"), "Bearer tok")
                let p = progress.map { String(decoding: $0, as: UTF8.self) } ?? "null"
                return (Data(#"{"version":\#(version),"progress":\#(p)}"#.utf8), 200)
            case ("PUT", "/v1/me/progress"):
                puts += 1
                let body = try JSONSerialization.jsonObject(with: req.httpBody!) as! [String: Any]
                if forceConflictOnce { forceConflictOnce = false; version += 1; return (Data(#"{"message":"x","version":\#(version)}"#.utf8), 409) }
                guard body["baseVersion"] as? Int == version else { return (Data(#"{"version":\#(version)}"#.utf8), 409) }
                progress = try JSONSerialization.data(withJSONObject: body["progress"]!)
                version += 1
                return (Data(#"{"version":\#(version),"user":\#(account(version))}"#.utf8), 200)
            case ("GET", "/v1/leaderboard"):
                return (Data(#"{"week":"2026-W51","entries":[{"rank":1,"name":"An","xp":300,"isMe":false},{"rank":2,"name":"Linh","xp":120,"isMe":true}]}"#.utf8), 200)
            case ("GET", "/v1/me/payments"):
                return (Data(#"[{"id":"p1","provider":"appstore","productId":"vn.tamngu.premium.yearly","amount":899000,"status":"PAID","createdAt":"2026-12-01T10:00:00.000Z"},{"id":"p2","provider":"momo","productId":"tutor:minh-anh","amount":250000,"status":"PAID","createdAt":"2026-12-02T10:00:00Z"}]"#.utf8), 200)
            case ("POST", "/v1/ai/roleplay"):
                return (Data(#"{"messages":[{"role":"correction","text":"Nên nói I would like."},{"role":"assistant","text":"Sure!","translation":"Được!"}],"remaining":3}"#.utf8), 200)
            case ("POST", "/v1/ai/tutor"):
                return (Data(#"{"message":"Bạn đã dùng hết lượt AI miễn phí hôm nay","code":"AI_QUOTA"}"#.utf8), 402)
            case ("GET", "/v1/tutors/minh-anh/slots"):
                XCTAssertEqual(URLComponents(url: req.url!, resolvingAgainstBaseURL: false)?.queryItems?.first?.value, "2026-12-24")
                return (Data(#"[{"time":"19:00","available":true},{"time":"20:00","available":false}]"#.utf8), 200)
            case ("POST", "/v1/bookings"):
                let body = try JSONSerialization.jsonObject(with: req.httpBody!) as! [String: Any]
                XCTAssertEqual(body["method"] as? String, "zalopay"); XCTAssertEqual(body["day"] as? String, "2026-12-24")
                return (Data(#"{"bookingId":"b1","paymentUrl":"https://sb-openapi.zalopay.vn/pay/abc"}"#.utf8), 201)
            case ("GET", "/v1/plans"):
                return (Data(#"{"plans":[{"id":"vn.tamngu.premium.lifetime","title":"Trọn đời","note":"","badge":"Mới","periodMonths":null,"trialDays":0,"referencePriceVnd":2490000},{"id":"vn.tamngu.premium.monthly","title":"Theo tháng","note":"Huỷ bất cứ lúc nào","badge":null,"periodMonths":1,"trialDays":3,"referencePriceVnd":129000}],"benefits":["Không quảng cáo"]}"#.utf8), 200)
            case ("GET", "/v1/me"):
                return (Data(#"{"message":"Phiên đăng nhập đã hết hạn"}"#.utf8), 401)
            default:
                return (Data(), 404)
            }
        }
    }
}

final class AccountSyncTests: XCTestCase {
    let base = URL(string: "https://api.test/v1")!
    var defaults: UserDefaults!
    override func setUp() { defaults = UserDefaults(suiteName: UUID().uuidString) }

    func makeProgress(day: String, minutes: Int, xp: Int, lessons: Set<String>, cards: [String: CardState] = [:]) -> LearnerProgress {
        LearnerProgress(totalXP: xp, activity: [day: DayActivity(minutes: minutes, xp: xp, lessons: lessons.count)], completedLessons: lessons, cards: cards)
    }

    func testMergeKeepsEverythingFromBothDevices() {
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        var a = makeProgress(day: "2026-12-17", minutes: 10, xp: 30, lessons: ["en.greetings.1"], cards: ["hello": CardState(due: t0, reps: 1)])
        a.savedWords = ["hello"]
        var b = makeProgress(day: "2026-12-17", minutes: 4, xp: 50, lessons: ["en.greetings.2"], cards: ["hello": CardState(due: t0.addingTimeInterval(9000), reps: 3), "thanks": CardState(due: t0)])
        b.activity["2026-12-18"] = DayActivity(minutes: 6, xp: 20, lessons: 1)
        b.savedWords = ["thanks"]; b.languages = [.japanese]
        let m = a.merged(with: b)
        XCTAssertEqual(m.completedLessons, ["en.greetings.1", "en.greetings.2"])
        XCTAssertEqual(m.activity["2026-12-17"], DayActivity(minutes: 10, xp: 50, lessons: 1))
        XCTAssertEqual(m.activity["2026-12-18"]?.minutes, 6)
        XCTAssertEqual(m.totalXP, 70)
        XCTAssertEqual(m.cards["hello"]?.reps, 3)
        XCTAssertNotNil(m.cards["thanks"])
        XCTAssertEqual(m.savedWords, ["hello", "thanks"])
        XCTAssertEqual(m.languages, [.english, .japanese])
        // Gộp hai lần không đổi kết quả
        XCTAssertEqual(m.merged(with: b), m)
    }

    func testSignInMergesLocalProgressAndSavesAccount() async throws {
        let server = FakeBackend()
        // Tài khoản đã có tiến độ từ máy khác
        server.progress = try APIClient.encoder.encode(makeProgress(day: "2026-12-10", minutes: 5, xp: 40, lessons: ["ja.food.1"]))
        server.version = 3
        let store = InMemoryProgressStore(makeProgress(day: "2026-12-17", minutes: 8, xp: 20, lessons: ["en.greetings.1"]))
        let api = APIClient(baseURL: base, tokens: InMemoryTokenStore(), fetch: server.fetch)
        let sync = ProgressSync(api: api, store: store, defaults: defaults)
        let auth = RemoteAuthRepository(api: api, store: store, sync: sync, profile: { UserProfile(name: "", email: "", since: "", isPremium: false, premiumUntil: nil, streakDays: 0, masteredWords: 0, badges: 0, dailyGoalMinutes: 0, todayMinutes: 0, languages: [], referralCode: "") })
        _ = try await auth.signIn(email: " LINH@example.com ", password: "matkhau123")

        XCTAssertEqual(api.tokens.accessToken, "tok")
        let p = await store.load()
        XCTAssertEqual(p.completedLessons, ["en.greetings.1", "ja.food.1"])
        XCTAssertEqual(p.totalXP, 60)
        XCTAssertEqual(p.name, "Linh"); XCTAssertEqual(p.email, "linh@example.com")
        XCTAssertTrue(p.isPremium); XCTAssertEqual(p.referralCode, "REF123"); XCTAssertEqual(p.dailyGoalMinutes, 30)
        XCTAssertEqual(p.premiumProductId, "vn.tamngu.premium.yearly")
        XCTAssertEqual(server.version, 4)
        let saved = try APIClient.decoder.decode(LearnerProgress.self, from: server.progress!)
        XCTAssertEqual(saved.completedLessons, p.completedLessons)
    }

    func testConflictIsRetriedAfterMerging() async throws {
        let server = FakeBackend()
        server.forceConflictOnce = true
        let store = InMemoryProgressStore(makeProgress(day: "2026-12-17", minutes: 8, xp: 20, lessons: ["en.greetings.1"]))
        let api = APIClient(baseURL: base, tokens: InMemoryTokenStore("tok"), fetch: server.fetch)
        let sync = ProgressSync(api: api, store: store, defaults: defaults)
        let user = try await sync.syncNow()
        XCTAssertEqual(user?.email, "linh@example.com")
        XCTAssertEqual(server.puts, 2)
        XCTAssertEqual(server.log.filter { $0 == "GET /v1/me/progress" }.count, 2)
    }

    func testNotSignedInDoesNothing() async throws {
        let server = FakeBackend()
        let api = APIClient(baseURL: base, tokens: InMemoryTokenStore(), fetch: server.fetch)
        let sync = ProgressSync(api: api, store: InMemoryProgressStore(), defaults: defaults)
        let user = try await sync.syncNow()
        XCTAssertNil(user)
        XCTAssertTrue(server.log.isEmpty)
    }

    func testErrorsMapToDomainErrors() async throws {
        let server = FakeBackend()
        server.signInStatus = 401
        let tokens = InMemoryTokenStore()
        let api = APIClient(baseURL: base, tokens: tokens, fetch: server.fetch)
        do { let _: SessionDTO = try await api.post("auth/sign-in", body: SignInBody(email: "a@b.c", password: "x")); XCTFail() }
        catch { XCTAssertEqual(error as? DomainError, .message("Email hoặc mật khẩu không đúng")) }
        // Token hết hạn → xoá token để app về trạng thái chưa đăng nhập
        tokens.save("tok")
        do { let _: AccountDTO = try await api.get("me"); XCTFail() } catch { XCTAssertNotNil(error as? DomainError) }
        XCTAssertNil(tokens.accessToken)
        let offline = APIClient(baseURL: base, tokens: tokens, fetch: { _ in throw URLError(.notConnectedToInternet) })
        do { let _: AccountDTO = try await offline.get("me"); XCTFail() } catch { XCTAssertEqual(error as? DomainError, .offline) }
    }

    func testRemoteRepositories() async throws {
        let server = FakeBackend()
        let api = APIClient(baseURL: base, tokens: InMemoryTokenStore("tok"), fetch: server.fetch)

        let ai = RemoteAIRepository(api: api)
        let reply = try await ai.roleplayReply(history: [ChatMessage(role: .assistant, text: "Hi"), ChatMessage(role: .correction, text: "bỏ"), ChatMessage(role: .user, text: "I want coffee")], language: .english, scenario: "cafe")
        XCTAssertEqual(reply.map(\.role), [.correction, .assistant])
        XCTAssertEqual(reply.last?.translation, "Được!")
        do { _ = try await ai.tutorAnswer(question: "a", imageData: nil); XCTFail() } catch { XCTAssertEqual(error as? DomainError, .aiLimitReached) }

        let pays = try await RemoteBillingRepository(api: api).history()
        XCTAssertEqual(pays.map(\.title), ["Premium · Theo năm", "Buổi học 1-1"])
        XCTAssertEqual(pays[0].amount, "899.000đ")
        XCTAssertTrue(pays[1].detail.contains("MoMo"))

        let tutors = RemoteTutorRepository(api: api)
        let day = ISO8601.parse("2026-12-24T02:00:00Z")!
        let slots = try await tutors.slots(tutorID: "minh-anh", day: day)
        XCTAssertEqual(slots.map(\.available), [true, false])
        let url = try await tutors.createBookingPayment(tutorID: "minh-anh", day: day, time: "19:00", method: .zaloPay)
        XCTAssertEqual(url.host(), "sb-openapi.zalopay.vn")

        let board = try await AccountUserRepository(local: LocalRepository(content: BundledContentSource(), store: InMemoryProgressStore()), api: api).leaderboard()
        XCTAssertEqual(board.first(where: \.isMe)?.rank, 2)
    }

    func testSignedOutFeaturesAskToSignIn() async throws {
        let api = APIClient(baseURL: base, tokens: InMemoryTokenStore(), fetch: { _ in XCTFail("không được gọi mạng"); return (Data(), 500) })
        do { _ = try await RemoteAIRepository(api: api).remainingFreeTurns(); XCTFail() } catch { XCTAssertEqual(error as? DomainError, .signInRequired) }
        do { _ = try await RemoteAIRepository(api: api).tutorAnswer(question: "x", imageData: nil); XCTFail() } catch { XCTAssertEqual(error as? DomainError, .signInRequired) }
        let history = try await RemoteBillingRepository(api: api).history()
        XCTAssertEqual(history, [])
    }
}

final class LearningContentTests: XCTestCase {
    func testPracticeSessionsUseContentSentences() async throws {
        let repo = LocalRepository(content: BundledContentSource(), store: InMemoryProgressStore())
        for kind in ["sentenceBuild", "fillBlank", "dictation", "speaking"] {
            let s = try await repo.session(lessonID: "practice.en.\(kind)")
            XCTAssertFalse(s.exercises.isEmpty, kind)
            XCTAssertTrue(s.exercises.allSatisfy { $0.kind.rawValue == kind }, kind)
        }
        let ja = try await repo.session(lessonID: "practice.ja.speaking")
        XCTAssertEqual(ja.exercises.first?.language, .japanese)
        // Luyện tập không tính là hoàn thành bài trong lộ trình
        let s = try await repo.session(lessonID: "practice.auto.sentenceBuild")
        _ = try await repo.complete(session: s, correct: s.exercises.count, minutes: 2)
        let p = await repo.store.load()
        XCTAssertTrue(p.completedLessons.isEmpty)
        XCTAssertGreaterThan(p.totalXP, 0)
    }

    func testGameWordsHaveAllLanguagesAndDistinctMeanings() async throws {
        let repo = LocalRepository(content: BundledContentSource(), store: InMemoryProgressStore())
        let words = try await repo.gameWords(count: 6)
        XCTAssertEqual(words.count, 6)
        XCTAssertEqual(Set(words.map(\.vietnamese)).count, 6)
        XCTAssertTrue(words.allSatisfy { !$0.english.isEmpty && !$0.japanese.isEmpty && !$0.chinese.isEmpty })
    }

    func testPronunciationGrader() {
        let perfect = PronunciationGrader.score(expected: "Hello, my name is Linh.", heard: "hello my name is linh", language: .english, seconds: 2)
        XCTAssertEqual(perfect.accuracy, 100); XCTAssertGreaterThanOrEqual(perfect.overall, 90); XCTAssertNil(perfect.weakWord)
        let partial = PronunciationGrader.score(expected: "Could I check in early?", heard: "could I check in", language: .english)
        XCTAssertEqual(partial.weakWord, "early"); XCTAssertEqual(partial.accuracy, 80)
        let silent = PronunciationGrader.score(expected: "こんにちは", heard: "", language: .japanese)
        XCTAssertEqual(silent.overall, 0)
    }
}

final class PremiumCatalogTests: XCTestCase {
    func testCatalogFromCMSIsCachedForOffline() async {
        let defaults = UserDefaults(suiteName: UUID().uuidString)!
        let server = FakeBackend()
        let online = RemoteBillingRepository(api: APIClient(baseURL: URL(string: "https://api.test/v1")!, tokens: InMemoryTokenStore(), fetch: server.fetch), defaults: defaults)
        let c = await online.catalog()
        XCTAssertEqual(c.plans.map(\.id), ["vn.tamngu.premium.lifetime", "vn.tamngu.premium.monthly"])
        XCTAssertNil(c.plans[0].periodMonths)
        XCTAssertEqual(c.benefits, ["Không quảng cáo"])
        let offline = RemoteBillingRepository(api: APIClient(baseURL: URL(string: "https://api.test/v1")!, tokens: InMemoryTokenStore(), fetch: { _ in throw URLError(.notConnectedToInternet) }), defaults: defaults)
        let cached = await offline.catalog()
        XCTAssertEqual(cached, c)
        let fresh = RemoteBillingRepository(api: APIClient(baseURL: URL(string: "https://api.test/v1")!, tokens: InMemoryTokenStore(), fetch: { _ in throw URLError(.notConnectedToInternet) }), defaults: UserDefaults(suiteName: UUID().uuidString)!)
        let fallback = await fresh.catalog()
        XCTAssertEqual(fallback, .fallback)
    }

    func testStoreKitMergeKeepsCMSOrderAndHidesUnavailable() {
        let infos = [
            PremiumPlanInfo(id: "a", title: "Theo năm", note: "n", badge: "Tiết kiệm nhất", periodMonths: 12, trialDays: 7, referencePriceVnd: 0),
            PremiumPlanInfo(id: "b", title: "Chưa duyệt", note: "", badge: nil, periodMonths: 1, trialDays: 0, referencePriceVnd: 0),
            PremiumPlanInfo(id: "c", title: "Theo tháng", note: "", badge: nil, periodMonths: 1, trialDays: 0, referencePriceVnd: 0),
        ]
        let plans = StoreKitPurchaseService.merge(infos, prices: ["c": "129.000 đ", "a": "899.000 đ"])
        XCTAssertEqual(plans.map(\.id), ["a", "c"])
        XCTAssertEqual(plans[0].displayPrice, "899.000 đ")
        XCTAssertTrue(plans[0].isBestValue); XCTAssertEqual(plans[0].trialDays, 7)
        XCTAssertFalse(plans[1].isBestValue)
    }
}

final class AIQuotaTests: XCTestCase {
    struct NoPremium: PurchaseService {
        func plans() async throws -> [PremiumPlan] { [] }
        func purchase(planID: String) async throws -> PurchaseOutcome { .cancelled }
        func restore() async throws {}
        func hasActivePremium() async -> Bool { false }
    }
    func quota(_ fetch: @escaping HTTPFetch, signedIn: Bool = true) -> CheckAIQuotaUseCase {
        let api = APIClient(baseURL: URL(string: "https://api.test/v1")!, tokens: InMemoryTokenStore(signedIn ? "tok" : nil), fetch: fetch)
        return CheckAIQuotaUseCase(ai: RemoteAIRepository(api: api), purchases: NoPremium())
    }

    /// Lỗi cũ: mất mạng / máy chủ lỗi bị coi là "hết lượt"
    func testOfflineOrServerErrorDoesNotShowLimit() async throws {
        try await quota({ _ in throw URLError(.cannotConnectToHost) }).ensureAvailable()
        try await quota({ _ in (Data(), 500) }).ensureAvailable()
    }

    func testOnlyBlocksWhenServerSaysZero() async throws {
        try await quota({ _ in (Data(#"{"remaining":2,"enabled":true}"#.utf8), 200) }).ensureAvailable()
        try await quota({ _ in (Data(#"{"remaining":null,"enabled":true}"#.utf8), 200) }).ensureAvailable()
        do { try await quota({ _ in (Data(#"{"remaining":0,"enabled":true}"#.utf8), 200) }).ensureAvailable(); XCTFail() }
        catch { XCTAssertEqual(error as? DomainError, .aiLimitReached) }
    }

    func testSignedOutAsksToSignIn() async {
        do { try await quota({ _ in XCTFail("không gọi mạng"); return (Data(), 500) }, signedIn: false).ensureAvailable(); XCTFail() }
        catch { XCTAssertEqual(error as? DomainError, .signInRequired) }
    }
}
