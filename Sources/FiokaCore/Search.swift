import Foundation

public struct SearchResult: Hashable, Identifiable, Sendable {
    public let bookmark: Bookmark
    /// Nil for a bookmark that isn't in any Space yet.
    public let space: Space.ID?
    public let place: String
    public var id: Int { bookmark.id }
}

extension Library {
    /// Every word has to match. Titles count for more than addresses, and starts of words for more than middles.
    public func search(_ query: String, limit: Int = 40) -> [SearchResult] {
        let words = Self.fold(query).split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty else { return [] }

        var seen = Set<Int>()
        var found: [(result: SearchResult, score: Int)] = []

        func consider(_ bookmark: Bookmark, space: Space.ID?, place: String) {
            guard seen.insert(bookmark.id).inserted, let score = Self.score(bookmark, words: words) else { return }
            found.append((SearchResult(bookmark: bookmark, space: space, place: place), score))
        }

        for space in spaces {
            for folder in space.folders {
                folder.allBookmarks.forEach { consider($0, space: space.id, place: space.name) }
            }
            space.favorites.forEach { consider($0, space: space.id, place: space.name) }
        }
        unsorted.forEach { consider($0, space: nil, place: "Loose") }

        return found.enumerated()
            .sorted { ($0.element.score, $1.offset) > ($1.element.score, $0.offset) } // equal scores keep their order
            .prefix(limit)
            .map(\.element.result)
    }

    static func score(_ bookmark: Bookmark, words: [String]) -> Int? {
        let title = fold(bookmark.title)
        let titleWords = title.split { !$0.isLetter && !$0.isNumber }
        let address = fold(bookmark.url.absoluteString)
        var total = 0
        for word in words {
            if title.hasPrefix(word) {
                total += 100
            } else if titleWords.contains(where: { $0.hasPrefix(word) }) {
                total += 60
            } else if title.contains(word) {
                total += 30
            } else if fold(bookmark.host).hasPrefix(word) {
                total += 25
            } else if address.contains(word) {
                total += 10
            } else {
                return nil
            }
        }
        return total
    }

    /// Ignores case and accents, so "saric" finds "Šarić". The letter đ has no accent to remove, so it's replaced.
    static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .lowercased()
            .replacingOccurrences(of: "đ", with: "d")
    }
}
