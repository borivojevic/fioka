import Foundation

/// One line of a Space's folder tree, as drawn from top to bottom.
public enum Row: Hashable, Identifiable, Sendable {
    case folder(Folder, depth: Int, isOpen: Bool)
    case bookmark(Bookmark, folder: Int, depth: Int)

    public var id: String {
        switch self {
        case .folder(let folder, _, _): "folder-\(folder.id)"
        case .bookmark(let bookmark, let folder, _): "folder-\(folder)-bookmark-\(bookmark.id)"
        }
    }
}

extension Space {
    /// The folder tree as a flat list: open folders are followed by what's inside them.
    public func rows(open: Set<Int>) -> [Row] {
        func rows(for folder: Folder, depth: Int) -> [Row] {
            let isOpen = open.contains(folder.id)
            let header = Row.folder(folder, depth: depth, isOpen: isOpen)
            guard isOpen else { return [header] }
            return [header]
                + folder.folders.flatMap { rows(for: $0, depth: depth + 1) }
                + folder.bookmarks.map { .bookmark($0, folder: folder.id, depth: depth + 1) }
        }
        return folders.flatMap { rows(for: $0, depth: 0) }
    }
}
