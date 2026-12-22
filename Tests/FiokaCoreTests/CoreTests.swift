import XCTest
@testable import FiokaCore

final class SearchTests: XCTestCase {
    private let library = Library.sample()

    func testSearchesEverySpace() {
        XCTAssertEqual(library.search("mail").first?.place, "Home")
        XCTAssertEqual(library.search("arcmark").first?.place, "Projects")
        XCTAssertEqual(library.search("sparkle").first?.place, "Loose")
    }

    func testTitlesBeatAddresses() {
        let results = library.search("linear").map(\.bookmark.title)
        XCTAssertEqual(Set(results.prefix(2)), ["Linear", "Linear Method"])
    }

    func testEveryWordMustMatch() {
        XCTAssertEqual(library.search("good food").map(\.bookmark.title), ["BBC Good Food"])
        XCTAssertTrue(library.search("good linear").isEmpty)
    }

    func testIgnoresAccentsAndCase() {
        let library = Library(spaces: [], unsorted: [Bookmark(id: 1, title: "Đorđe Šarić", url: URL(string: "https://a.rs")!)])
        XCTAssertEqual(library.search("djordje").count, 0)
        XCTAssertEqual(library.search("dorde").count, 1)
        XCTAssertEqual(library.search("SARIC").count, 1)
    }

    func testBlankQueryFindsNothing() {
        XCTAssertTrue(library.search("   ").isEmpty)
    }
}

final class RowTests: XCTestCase {
    func testOpenFoldersShowWhatIsInside() {
        let mark = Bookmark(id: 9, title: "Leaf", url: URL(string: "https://a.b")!)
        let space = Space(id: "S", name: "S", folders: [Folder(id: 1, name: "A", folders: [Folder(id: 2, name: "B", bookmarks: [mark])])])
        XCTAssertEqual(space.rows(open: []).map(\.id), ["folder-1"])
        XCTAssertEqual(space.rows(open: [1]).map(\.id), ["folder-1", "folder-2"])
        XCTAssertEqual(space.rows(open: [1, 2]).map(\.id), ["folder-1", "folder-2", "folder-2-bookmark-9"])
    }

    func testSampleBookmarksHaveTheirOwnIDs() {
        let library = Library.sample()
        let ids = library.spaces.flatMap { $0.favorites + $0.folders.flatMap(\.allBookmarks) }.map(\.id) + library.unsorted.map(\.id)
        XCTAssertEqual(ids.count, Set(ids).count)
    }
}

final class SwipeTests: XCTestCase {
    func testALongSwipeMovesToTheNextSpace() {
        var swipe = SwipeTracker()
        _ = swipe.handle(dx: -10, dy: 1, phase: .began, width: 352)
        XCTAssertEqual(swipe.handle(dx: -90, dy: 0, phase: .changed, width: 352), .drag(-100))
        XCTAssertEqual(swipe.handle(dx: 0, dy: 0, phase: .ended, width: 352), .settle(1))
        XCTAssertEqual(swipe.handle(dx: -40, dy: 0, phase: .momentum, width: 352), .swallow)
    }

    func testAShortSlowSwipeComesBack() {
        var swipe = SwipeTracker()
        _ = swipe.handle(dx: 5, dy: 0, phase: .began, width: 352)
        _ = swipe.handle(dx: 5, dy: 0, phase: .changed, width: 352)
        XCTAssertEqual(swipe.handle(dx: 0, dy: 0, phase: .ended, width: 352), .settle(0))
    }

    func testAFlickIsEnough() {
        var swipe = SwipeTracker()
        _ = swipe.handle(dx: 20, dy: 0, phase: .began, width: 352)
        _ = swipe.handle(dx: 25, dy: 2, phase: .changed, width: 352)
        XCTAssertEqual(swipe.handle(dx: 0, dy: 0, phase: .ended, width: 352), .settle(-1))
    }

    func testScrollingAListIsLeftAlone() {
        var swipe = SwipeTracker()
        XCTAssertEqual(swipe.handle(dx: 1, dy: 8, phase: .began, width: 352), .pass)
        XCTAssertEqual(swipe.handle(dx: 60, dy: 9, phase: .changed, width: 352), .pass, "the direction is set by how it starts")
        XCTAssertEqual(swipe.handle(dx: 0, dy: 0, phase: .ended, width: 352), .pass)
    }

    func testTheEndsResist() {
        XCTAssertLessThan(SwipeTracker.resisted(100, index: 0, count: 3), 30)
        XCTAssertEqual(SwipeTracker.resisted(-100, index: 0, count: 3), -100)
        XCTAssertGreaterThan(SwipeTracker.resisted(-100, index: 2, count: 3), -30)
    }
}

final class GeometryTests: XCTestCase {
    private let laptop = (frame: CGRect(x: 0, y: 0, width: 1512, height: 982), visible: CGRect(x: 0, y: 0, width: 1512, height: 944))
    private let left = (frame: CGRect(x: -1920, y: 0, width: 1920, height: 1080), visible: CGRect(x: -1920, y: 0, width: 1920, height: 1055))

    func testTheDrawerFitsBelowTheMenuBar() {
        for visible in [laptop.visible, CGRect(x: 0, y: 0, width: 1024, height: 640)] {
            let window = DrawerMetrics.window(screen: visible, visible: visible)
            XCTAssertGreaterThanOrEqual(window.minY, visible.minY)
            XCTAssertLessThanOrEqual(window.maxY, visible.maxY)
            XCTAssertEqual(window.minX, visible.minX)
        }
    }

    func testPushingAgainstTheEdge() {
        XCTAssertEqual(ScreenEdge.screen(touchedBy: CGPoint(x: 0, y: 470), screens: [laptop]), 0)
        XCTAssertNil(ScreenEdge.screen(touchedBy: CGPoint(x: 12, y: 470), screens: [laptop]))
        XCTAssertNil(ScreenEdge.screen(touchedBy: CGPoint(x: 0, y: 975), screens: [laptop]), "the Apple menu's corner")
    }

    func testAnEdgeSharedWithAnotherScreenDoesNotCount() {
        XCTAssertNil(ScreenEdge.screen(touchedBy: CGPoint(x: 0, y: 470), screens: [laptop, left]))
        XCTAssertEqual(ScreenEdge.screen(touchedBy: CGPoint(x: -1920, y: 470), screens: [laptop, left]), 1)
    }
}

final class StyleTests: XCTestCase {
    func testGuessesAnIconFromTheName() {
        XCTAssertEqual(SpaceStyle.suggested(for: "Side projects", at: 0).symbol, "hammer")
        XCTAssertEqual(SpaceStyle.suggested(for: "Kuća", at: 1).symbol, "house")
        XCTAssertEqual(SpaceStyle.suggested(for: "???", at: 9).symbol, "square.grid.2x2")
    }
}

final class LibraryFileTests: XCTestCase {
    func testSavesAndLoads() throws {
        let file = LibraryFile(url: FileManager.default.temporaryDirectory.appending(path: "fioka-\(UUID())/library.json"))
        XCTAssertNil(file.load())
        let library = Library.sample(now: Date(timeIntervalSinceReferenceDate: 0))
        try file.save(library)
        XCTAssertEqual(file.load(), library)
        file.remove()
        XCTAssertNil(file.load())
    }
}
