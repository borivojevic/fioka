import XCTest
@testable import FiokaCore

final class RaindropTests: XCTestCase {
    private let user = """
    {"result":true,"user":{"_id":1,"groups":[
      {"title":"Work","hidden":false,"sort":0,"collections":[10,11]},
      {"title":"Home","hidden":true,"sort":1,"collections":[20]}]}}
    """
    private let roots = """
    {"items":[{"_id":10,"title":"Planning","sort":0},{"_id":11,"title":"Docs","sort":1},
              {"_id":20,"title":"Recipes","sort":0},{"_id":30,"title":"Stray","sort":0}]}
    """
    private let nested = """
    {"items":[{"_id":12,"title":"Old plans","sort":1,"parent":{"$id":10}},
              {"_id":13,"title":"New plans","sort":2,"parent":{"$id":10}},
              {"title":"no id, can't be read"}]}
    """

    private func item(_ id: Int, _ title: String, in collection: Int, link: String? = nil, important: Bool = false,
                      created: String = "2026-12-20T10:00:00.518Z") -> String {
        """
        {"_id":\(id),"title":"\(title)","link":"\(link ?? "https://example.com/\(id)")","created":"\(created)",
         "important":\(important),"collection":{"$ref":"collections","$id":\(collection)}}
        """
    }

    /// Answers like Raindrop, with the bookmarks split into pages.
    private func client(items: [String], status: @escaping @Sendable (Int) -> Int = { _ in 200 },
                        log: Log = Log()) -> RaindropClient {
        let (user, roots, nested) = (user, roots, nested)
        return RaindropClient(token: "secret", transport: { request in
            let call = await log.add(request)
            let url = request.url!
            let body: String
            switch url.path() {
            case "/rest/v1/user": body = user
            case "/rest/v1/collections": body = roots
            case "/rest/v1/collections/childrens": body = nested
            case "/rest/v1/raindrops/0":
                let query = URLComponents(url: url, resolvingAgainstBaseURL: false)!.queryItems!
                let page = Int(query.first { $0.name == "page" }!.value!)!
                body = "{\"items\":[" + items.dropFirst(page * 50).prefix(50).joined(separator: ",") + "]}"
            default: body = "{}"
            }
            let response = HTTPURLResponse(url: url, statusCode: status(call), httpVersion: nil, headerFields: nil)!
            return (Data(body.utf8), response)
        }, pause: { _ in await log.paused() })
    }

    actor Log {
        var requests: [URLRequest] = []
        var pauses = 0
        func add(_ request: URLRequest) -> Int { requests.append(request); return requests.count }
        func paused() { pauses += 1 }
    }

    func testGroupsBecomeSpacesAndCollectionsBecomeFolders() async throws {
        let library = try await client(items: [item(1, "Roadmap", in: 10), item(2, "Plan", in: 13)]).library()
        XCTAssertEqual(library.spaces.map(\.name), ["Work", "Home"])
        XCTAssertEqual(library.spaces[0].folders.map(\.name), ["Planning", "Docs", "Stray"])
        XCTAssertEqual(library.spaces[0].folders[0].folders.map(\.name), ["New plans", "Old plans"])
        XCTAssertEqual(library.spaces[0].folders[0].allBookmarks.map(\.title), ["Roadmap", "Plan"])
    }

    func testFavoritesComeFromAnywhereInTheSpace() async throws {
        let library = try await client(items: [
            item(1, "Deep", in: 13, important: true), item(2, "Plain", in: 10), item(3, "Soup", in: 20, important: true),
        ]).library()
        XCTAssertEqual(library.spaces[0].favorites.map(\.title), ["Deep"])
        XCTAssertEqual(library.spaces[1].favorites.map(\.title), ["Soup"])
    }

    func testReadsEveryPageAndSkipsRepeats() async throws {
        let log = Log()
        let items = (1...120).map { item($0, "Bookmark \($0)", in: 11) } + [item(120, "Again", in: 11)]
        let library = try await client(items: items, log: log).library()
        XCTAssertEqual(library.spaces[0].folders[1].bookmarks.count, 120)
        let pages = await log.requests.filter { $0.url!.path().contains("raindrops") }.count
        XCTAssertEqual(pages, 3)
    }

    func testOnlyReadsAndSendsTheTokenOnlyToRaindrop() async throws {
        let log = Log()
        _ = try await client(items: [], log: log).library()
        for request in await log.requests {
            XCTAssertEqual(request.httpMethod, "GET")
            XCTAssertEqual(request.url?.host(), "api.raindrop.io")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer secret")
        }
    }

    func testLeavesOutAnythingThatIsNotAWebAddress() async throws {
        let library = try await client(items: [
            item(1, "File", in: 10, link: "file:///etc/passwd"), item(2, "Script", in: 10, link: "javascript:alert(1)"),
            item(3, "", in: 10, link: "https://www.example.com/x"),
        ]).library()
        XCTAssertEqual(library.spaces[0].folders[0].bookmarks.map(\.title), ["example.com"])
    }

    func testUnsortedBookmarksAreLooseForAWeek() async throws {
        let now = Raindrop.date("2026-12-22T10:00:00Z")!
        let library = try await client(items: [
            item(1, "Fresh", in: -1, created: "2026-12-22T08:00:00Z"), item(2, "Older", in: -1, created: "2026-12-17T08:00:00.000Z"),
            item(3, "Gone", in: -1, created: "2026-12-01T08:00:00Z"),
        ]).library(now: now)
        let loose = library.loose(now: now)
        XCTAssertEqual(loose.map(\.bookmark.title), ["Fresh", "Older"])
        XCTAssertEqual(loose.map(\.age), ["today", "5 days"])
        XCTAssertGreaterThan(loose[0].opacity, loose[1].opacity)
        XCTAssertEqual(library.search("gone").map(\.place), ["Loose"], "still found by search")
    }

    func testBadToken() async {
        await assert(.badToken) { try await self.client(items: [], status: { _ in 401 }).library() }
    }

    func testWaitsWhenLimitedThenGoesOn() async throws {
        let log = Log()
        let library = try await client(items: [item(1, "A", in: 10)], status: { $0 == 1 ? 429 : 200 }, log: log).library()
        XCTAssertEqual(library.spaces.count, 2)
        let pauses = await log.pauses
        XCTAssertEqual(pauses, 1)
    }

    func testGivesUpWhenStillLimited() async {
        await assert(.tooManyRequests) { try await self.client(items: [], status: { _ in 429 }).library() }
    }

    func testOffline() async {
        let client = RaindropClient(token: "x", transport: { _ in throw URLError(.notConnectedToInternet) })
        await assert(.offline) { try await client.library() }
    }

    func testNoGroupsStillGivesASpace() {
        let library = Library(groups: [], collections: [], items: [], updated: Date())
        XCTAssertEqual(library.spaces.map(\.name), ["Bookmarks"])
    }

    func testCollectionsThatContainEachOtherDoNotLoop() {
        let loop = [
            Raindrop.Collection(id: 1, title: "A", sort: 0, parent: nil),
            Raindrop.Collection(id: 2, title: "B", sort: 0, parent: .init(id: 3)),
            Raindrop.Collection(id: 3, title: "C", sort: 0, parent: .init(id: 2)),
        ]
        let library = Library(groups: [.init(title: "S", collections: [1, 2])], collections: loop, items: [], updated: Date())
        XCTAssertEqual(library.spaces[0].folders.count, 2)
    }

    private func assert(_ expected: RaindropError, _ work: () async throws -> Library) async {
        do {
            _ = try await work()
            XCTFail("expected \(expected)")
        } catch {
            XCTAssertEqual(error as? RaindropError, expected)
        }
    }
}
