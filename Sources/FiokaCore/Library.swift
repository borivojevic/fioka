import Foundation

public struct Bookmark: Codable, Hashable, Identifiable, Sendable {
    public let id: Int
    public var title: String
    public var url: URL
    public var added: Date?

    public init(id: Int, title: String, url: URL, added: Date? = nil) {
        self.id = id
        self.title = title
        self.url = url
        self.added = added
    }

    public var host: String {
        let host = url.host() ?? ""
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }

    /// The letter shown in place of an icon.
    public var initial: String {
        let letter = title.first { $0.isLetter || $0.isNumber } ?? host.first ?? "•"
        return letter.uppercased()
    }

    /// Bookmarks come from the network, so only web addresses are ever opened.
    public var isWebLink: Bool {
        ["http", "https"].contains(url.scheme?.lowercased() ?? "")
    }
}

public struct Folder: Codable, Hashable, Identifiable, Sendable {
    public let id: Int
    public var name: String
    public var bookmarks: [Bookmark]
    public var folders: [Folder]

    public init(id: Int, name: String, bookmarks: [Bookmark] = [], folders: [Folder] = []) {
        self.id = id
        self.name = name
        self.bookmarks = bookmarks
        self.folders = folders
    }

    /// Bookmarks here and in every folder inside.
    public var allBookmarks: [Bookmark] { bookmarks + folders.flatMap(\.allBookmarks) }
}

public struct Space: Codable, Hashable, Identifiable, Sendable {
    /// The Raindrop group's name: groups have no ID of their own.
    public let id: String
    public var name: String
    public var favorites: [Bookmark]
    public var folders: [Folder]

    public init(id: String, name: String, favorites: [Bookmark] = [], folders: [Folder] = []) {
        self.id = id
        self.name = name
        self.favorites = favorites
        self.folders = folders
    }
}

public struct Library: Codable, Hashable, Sendable {
    public var spaces: [Space]
    /// Saved, but not in any folder yet. Belongs to no Space.
    public var unsorted: [Bookmark]
    public var updated: Date?

    public init(spaces: [Space], unsorted: [Bookmark] = [], updated: Date? = nil) {
        self.spaces = spaces
        self.unsorted = unsorted
        self.updated = updated
    }

    /// How long an unsorted bookmark stays in the drawer. After that it's still in Raindrop and in search.
    public static let looseDays = 7.0

    /// Unsorted bookmarks from the last week, newest first.
    public func loose(now: Date = Date()) -> [Loose] {
        unsorted
            .compactMap { bookmark -> Loose? in
                guard let added = bookmark.added else { return nil }
                let days = max(0, now.timeIntervalSince(added) / 86_400)
                return days < Self.looseDays ? Loose(bookmark: bookmark, days: days) : nil
            }
            .sorted { $0.days < $1.days }
    }
}

public struct Loose: Hashable, Identifiable, Sendable {
    public let bookmark: Bookmark
    public let days: Double
    public var id: Int { bookmark.id }

    /// 1 when just saved, 0.55 at the end of the week: faded, but still readable on black.
    public var opacity: Double { 1 - 0.45 * min(1, days / Library.looseDays) }

    public var age: String {
        switch Int(days) {
        case 0: "today"
        case 1: "1 day"
        case let n: "\(n) days"
        }
    }
}
