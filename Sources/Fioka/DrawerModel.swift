import AppKit
import FiokaCore
import SwiftUI

/// Everything the drawer shows, and what happens when you use it.
@MainActor
final class DrawerModel: ObservableObject {
    enum Sync: Equatable { case idle, working, failed(String) }

    @Published private(set) var library: Library
    @Published private(set) var isConnected = false
    @Published private(set) var sync = Sync.idle
    @Published var isOpen = false
    @Published var query = "" { didSet { if query != oldValue { selection = query.isEmpty ? nil : results.first.map { "result-\($0.id)" } } } }
    @Published var drag: CGFloat = 0
    @Published var selection: String?
    @Published private(set) var lastOpened: Int?
    @Published private(set) var index = 0
    @Published private(set) var openFolders: Set<Int>
    @Published private var styles: [Space.ID: SpaceStyle]
    /// Raised to put the cursor in the search field.
    @Published var searchRequests = 0

    var showSettings: () -> Void = {}
    var close: () -> Void = {}

    let isFirstRun: Bool
    private let defaults: UserDefaults
    private let file: LibraryFile
    private var refreshing: Task<Void, Never>?

    init(defaults: UserDefaults = .standard, file: LibraryFile = .standard, library: Library? = nil) {
        self.defaults = defaults
        self.file = file
        isFirstRun = !defaults.bool(forKey: "hasRun")
        defaults.set(true, forKey: "hasRun")
        let library = library ?? file.load() ?? .sample()
        self.library = library
        styles = defaults.data(forKey: "styles").flatMap { try? JSONDecoder().decode([Space.ID: SpaceStyle].self, from: $0) } ?? [:]
        openFolders = Set(defaults.array(forKey: "openFolders") as? [Int] ?? library.spaces.compactMap { $0.folders.first?.id })
        index = library.spaces.firstIndex { $0.id == defaults.string(forKey: "space") } ?? 0
    }

    // MARK: What's shown

    var spaces: [Space] { library.spaces }
    var space: Space { spaces[index] }
    var isSearching: Bool { !query.trimmingCharacters(in: .whitespaces).isEmpty }
    var results: [SearchResult] { library.search(query) }

    func style(of space: Space) -> SpaceStyle {
        styles[space.id] ?? .suggested(for: space.name, at: spaces.firstIndex { $0.id == space.id } ?? 0)
    }

    func setStyle(_ style: SpaceStyle, of space: Space) {
        styles[space.id] = style
        defaults.set(try? JSONEncoder().encode(styles), forKey: "styles")
    }

    // MARK: Moving around

    func go(to index: Int) {
        guard spaces.indices.contains(index) else { return }
        self.index = index
        selection = nil
        query = ""
        defaults.set(space.id, forKey: "space")
    }

    func toggle(_ folder: Folder) {
        if openFolders.remove(folder.id) == nil { openFolders.insert(folder.id) }
        defaults.set(Array(openFolders), forKey: "openFolders")
    }

    func open(_ bookmark: Bookmark) {
        guard bookmark.isWebLink else { return }
        lastOpened = bookmark.id
        NSWorkspace.shared.open(bookmark.url)
        close()
    }

    /// What the arrow keys step through, in the order it's drawn.
    private var stops: [(id: String, act: () -> Void)] {
        if isSearching { return results.map { result in ("result-\(result.id)", { self.open(result.bookmark) }) } }
        let favorites = space.favorites.map { mark in ("favorite-\(mark.id)", { self.open(mark) }) }
        let rows = space.rows(open: openFolders).map { row -> (String, () -> Void) in
            switch row {
            case .folder(let folder, _, _): (row.id, { withAnimation(.snappy(duration: 0.2)) { self.toggle(folder) } })
            case .bookmark(let mark, _, _): (row.id, { self.open(mark) })
            }
        }
        let loose = library.loose().map { item in ("loose-\(item.id)", { self.open(item.bookmark) }) }
        return favorites + rows + loose
    }

    func moveSelection(by step: Int) {
        let ids = stops.map(\.id)
        guard !ids.isEmpty else { return }
        guard let current = selection.flatMap(ids.firstIndex) else {
            selection = step > 0 ? ids.first : ids.last
            return
        }
        selection = ids[min(max(current + step, 0), ids.count - 1)]
    }

    func activateSelection() {
        stops.first { $0.id == selection }?.act()
    }

    // MARK: Raindrop

    /// Picks up the saved token, if there is one, and refreshes.
    func connect() {
        isConnected = Keychain.token != nil
        if !isConnected, file.load() != nil { file.remove(); show(.sample()) }
        refresh()
    }

    func connect(token: String) {
        let token = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !token.isEmpty else { return }
        guard Keychain.save(token) else {
            sync = .failed("Couldn't save the token in your Mac's keychain.")
            return
        }
        isConnected = true
        refresh()
    }

    func disconnect() {
        refreshing?.cancel()
        refreshing = nil
        Keychain.remove()
        file.remove()
        isConnected = false
        sync = .idle
        show(.sample())
    }

    func refreshIfOld() {
        if (library.updated ?? .distantPast).timeIntervalSinceNow < -300 { refresh() }
    }

    func refresh() {
        guard refreshing == nil, let token = Keychain.token else { return }
        sync = .working
        refreshing = Task {
            defer { refreshing = nil }
            do {
                let fresh = try await RaindropClient(token: token).library()
                guard !Task.isCancelled else { return }
                try? file.save(fresh)
                show(fresh)
                sync = .idle
            } catch {
                guard !Task.isCancelled else { return }
                sync = .failed((error as? RaindropError)?.message ?? "Couldn't refresh. Try again later.")
            }
        }
    }

    /// Swaps the library, staying in the same Space when it still exists.
    private func show(_ fresh: Library) {
        let current = space.id
        let isNew = Set(library.spaces.map(\.id)).isDisjoint(with: fresh.spaces.map(\.id))
        index = 0
        library = fresh
        index = fresh.spaces.firstIndex { $0.id == current } ?? 0
        if isNew { openFolders = Set(fresh.spaces.compactMap { $0.folders.first?.id }) }
    }
}
