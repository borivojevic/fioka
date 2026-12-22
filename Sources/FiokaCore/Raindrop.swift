import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// What Raindrop sends, reduced to the fields Fioka uses. https://developer.raindrop.io
enum Raindrop {
    struct Ref: Decodable {
        let id: Int
        enum CodingKeys: String, CodingKey { case id = "$id" }
    }

    struct Group: Decodable {
        let title: String
        let collections: [Int]
    }

    struct User: Decodable { let groups: [Group] }
    struct UserResponse: Decodable { let user: User }

    struct Collection: Decodable {
        let id: Int
        let title: String
        let sort: Int?
        let parent: Ref?
        enum CodingKeys: String, CodingKey { case id = "_id", title, sort, parent }
    }

    struct Item: Decodable {
        let id: Int
        let title: String
        let link: String
        let created: String?
        let important: Bool?
        let collection: Ref?
        enum CodingKeys: String, CodingKey { case id = "_id", title, link, created, important, collection }
    }

    /// A list where one entry that can't be read doesn't lose the others.
    struct List<Element: Decodable>: Decodable {
        let items: [Element]
        /// Entries sent, including any that couldn't be read: tells whether the page was full.
        let sent: Int

        private struct Attempt: Decodable {
            let value: Element?
            init(from decoder: Decoder) { value = try? Element(from: decoder) }
        }

        private enum CodingKeys: String, CodingKey { case items }

        init(from decoder: Decoder) throws {
            let attempts = try decoder.container(keyedBy: CodingKeys.self).decode([Attempt].self, forKey: .items)
            items = attempts.compactMap(\.value)
            sent = attempts.count
        }
    }

    static let unsorted = -1

    static func date(_ text: String?) -> Date? {
        guard let text else { return nil }
        let precise = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
        return (try? precise.parse(text)) ?? (try? Date.ISO8601FormatStyle().parse(text))
    }
}

extension Library {
    static let favoritesShown = 8

    /// Groups become Spaces, collections become folders, and favorites become the icons on top.
    init(groups: [Raindrop.Group], collections: [Raindrop.Collection], items: [Raindrop.Item], updated: Date) {
        var marks: [Int: [(bookmark: Bookmark, isFavorite: Bool)]] = [:]
        var seen = Set<Int>()
        for item in items where seen.insert(item.id).inserted { // a page can repeat an item if one is saved meanwhile
            guard let url = URL(string: item.link) else { continue }
            let title = item.title.trimmingCharacters(in: .whitespacesAndNewlines)
            var bookmark = Bookmark(id: item.id, title: title, url: url, added: Raindrop.date(item.created))
            guard bookmark.isWebLink else { continue }
            if title.isEmpty { bookmark.title = bookmark.host }
            marks[item.collection?.id ?? Raindrop.unsorted, default: []].append((bookmark, item.important ?? false))
        }

        let byID = Dictionary(collections.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let roots = collections.filter { $0.parent.map { byID[$0.id] == nil } ?? true }
        let children = Dictionary(grouping: collections.filter { $0.parent.map { byID[$0.id] != nil } ?? false }) { $0.parent!.id }

        func folder(_ collection: Raindrop.Collection, inside ancestors: Set<Int> = []) -> Folder {
            let path = ancestors.union([collection.id])
            let inner = (children[collection.id] ?? [])
                .filter { !path.contains($0.id) }
                .sorted { ($0.sort ?? 0, $1.title) > ($1.sort ?? 0, $0.title) } // Raindrop sorts from high to low
            return Folder(id: collection.id, name: collection.title,
                          bookmarks: (marks[collection.id] ?? []).map(\.bookmark),
                          folders: inner.map { folder($0, inside: path) })
        }

        var placed = Set<Int>()
        var names = Set<String>()
        var spaces: [Space] = groups.map { group in
            var id = group.title
            while !names.insert(id).inserted { id += "+" } // two groups may share a name
            let members = group.collections.compactMap { byID[$0] }.filter { placed.insert($0.id).inserted }
            return Space(id: id, name: group.title, folders: members.map { folder($0) })
        }
        let strays = roots.filter { !placed.contains($0.id) }.map { folder($0) }
        if spaces.isEmpty {
            spaces = [Space(id: "Bookmarks", name: "Bookmarks", folders: strays)]
        } else {
            spaces[0].folders += strays
        }

        let favorites = Set(marks.values.joined().filter(\.isFavorite).map(\.bookmark.id))
        for index in spaces.indices {
            spaces[index].favorites = Array(
                spaces[index].folders.flatMap(\.allBookmarks)
                    .filter { favorites.contains($0.id) }
                    .prefix(Self.favoritesShown)
            )
        }
        self.init(spaces: spaces, unsorted: (marks[Raindrop.unsorted] ?? []).map(\.bookmark), updated: updated)
    }
}

public enum RaindropError: Error, Equatable, Sendable {
    case badToken, tooManyRequests, offline, unavailable(Int), unreadable

    public var message: String {
        switch self {
        case .badToken: "Raindrop didn't accept the token. Copy the test token again and reconnect."
        case .tooManyRequests: "Raindrop is limiting requests. Try again in a minute."
        case .offline: "Can't reach Raindrop. Showing the bookmarks saved on this Mac."
        case .unavailable(let status): "Raindrop answered with an error (\(status)). Try again later."
        case .unreadable: "Raindrop sent something Fioka couldn't read."
        }
    }
}

/// Reads bookmarks from Raindrop. It has no way to change them.
public struct RaindropClient: Sendable {
    public typealias Transport = @Sendable (URLRequest) async throws -> (Data, URLResponse)

    static let base = URL(string: "https://api.raindrop.io/rest/v1/")!
    static let pageSize = 50

    let token: String
    let transport: Transport
    let pause: @Sendable (TimeInterval) async throws -> Void

    public init(
        token: String,
        transport: @escaping Transport = { try await URLSession.shared.data(for: $0) },
        pause: @escaping @Sendable (TimeInterval) async throws -> Void = { try await Task.sleep(for: .seconds($0)) }
    ) {
        self.token = token
        self.transport = transport
        self.pause = pause
    }

    public func library(now: Date = Date()) async throws -> Library {
        async let user: Raindrop.UserResponse = get("user")
        async let roots: Raindrop.List<Raindrop.Collection> = get("collections")
        async let nested: Raindrop.List<Raindrop.Collection> = get("collections/childrens")
        let items = try await allItems()
        return try await Library(groups: user.user.groups, collections: roots.items + nested.items, items: items, updated: now)
    }

    /// Collection 0 is everything except the trash.
    private func allItems() async throws -> [Raindrop.Item] {
        var items: [Raindrop.Item] = []
        for page in 0..<1000 {
            let list: Raindrop.List<Raindrop.Item> = try await get("raindrops/0", [
                URLQueryItem(name: "perpage", value: "\(Self.pageSize)"),
                URLQueryItem(name: "page", value: "\(page)"),
            ])
            items += list.items
            if list.sent < Self.pageSize { break }
        }
        return items
    }

    private func get<Value: Decodable>(_ path: String, _ query: [URLQueryItem] = []) async throws -> Value {
        var url = Self.base.appending(path: path)
        if !query.isEmpty { url.append(queryItems: query) }
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        for attempt in 0... {
            let data: Data, response: URLResponse
            do {
                (data, response) = try await transport(request)
            } catch is URLError {
                throw RaindropError.offline
            }
            let http = response as? HTTPURLResponse
            switch http?.statusCode ?? 0 {
            case 200..<300:
                do { return try JSONDecoder().decode(Value.self, from: data) } catch { throw RaindropError.unreadable }
            case 401, 403:
                throw RaindropError.badToken
            case 429:
                guard attempt < 2 else { throw RaindropError.tooManyRequests }
                let reset = http?.value(forHTTPHeaderField: "X-RateLimit-Reset").flatMap(TimeInterval.init)
                let wait = reset.map { $0 - Date().timeIntervalSince1970 } ?? 30
                try await pause(min(max(wait, 1), 65))
            case let status:
                throw RaindropError.unavailable(status)
            }
        }
        throw RaindropError.tooManyRequests
    }
}
