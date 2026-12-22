import Foundation

/// The copy of the library kept on this Mac, so the drawer opens full, even offline.
public struct LibraryFile: Sendable {
    public let url: URL

    public init(url: URL) { self.url = url }

    public static var standard: LibraryFile {
        LibraryFile(url: URL.applicationSupportDirectory.appending(path: "Fioka/library.json"))
    }

    public func load() -> Library? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Library.self, from: data)
    }

    public func save(_ library: Library) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(library).write(to: url, options: .atomic)
    }

    public func remove() {
        try? FileManager.default.removeItem(at: url)
    }
}
