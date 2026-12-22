import FiokaCore
import SwiftUI

/// One Space: favorites on top, folders below, then what's been saved this week and not sorted yet.
struct SpacePage: View {
    @ObservedObject var model: DrawerModel
    let space: Space
    let style: SpaceStyle

    var body: some View {
        let loose = model.library.loose()
        ScrollViewReader { scroll in
            ScrollView(showsIndicators: false) {
                LazyVStack(alignment: .leading, spacing: 0) {
                    Text(space.name)
                        .font(.system(size: 21, weight: .bold))
                        .foregroundStyle(style.color)
                        .lineLimit(1)
                        .padding(.horizontal, 12)
                        .padding(.bottom, 12)
                        .accessibilityAddTraits(.isHeader)

                    if !space.favorites.isEmpty {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                            ForEach(space.favorites) { mark in
                                FavoriteTile(mark: mark, style: style, isMarked: isMarked(mark), isSelected: model.selection == "favorite-\(mark.id)") {
                                    model.open(mark)
                                }
                                .id("favorite-\(mark.id)")
                            }
                        }
                        .padding(.bottom, 14)
                    }

                    ForEach(space.rows(open: model.openFolders)) { row in
                        switch row {
                        case .folder(let folder, let depth, let isOpen):
                            FolderRow(folder: folder, isOpen: isOpen, style: style, isSelected: model.selection == row.id) {
                                withAnimation(.snappy(duration: 0.2)) { model.toggle(folder) }
                            }
                            .padding(.leading, CGFloat(depth) * 18)
                        case .bookmark(let mark, _, let depth):
                            BookmarkRow(mark: mark, background: isMarked(mark) ? style.dim : nil, isSelected: model.selection == row.id) {
                                model.open(mark)
                            }
                            .padding(.leading, CGFloat(depth) * 18)
                        }
                    }

                    if space.folders.isEmpty && space.favorites.isEmpty {
                        Text("Nothing here yet. Add a collection to this group in Raindrop.")
                            .font(.system(size: 13)).foregroundStyle(Color.quiet).padding(12)
                    }

                    if !loose.isEmpty {
                        HStack {
                            Text("Loose")
                            Spacer()
                            Text("Fades after a week")
                        }
                        .font(.system(size: 12))
                        .foregroundStyle(Color.quiet)
                        .padding(EdgeInsets(top: 16, leading: 12, bottom: 4, trailing: 12))

                        ForEach(loose) { item in
                            LooseRow(item: item, isSelected: model.selection == "loose-\(item.id)") { model.open(item.bookmark) }
                                .id("loose-\(item.id)")
                        }
                    }
                }
                .padding(.leading, 12)
                .padding(.trailing, 18)
            }
            .onChange(of: model.selection) { _, selection in
                if let selection { scroll.scrollTo(selection) }
            }
        }
    }

    private func isMarked(_ mark: Bookmark) -> Bool { mark.id == model.lastOpened }
}

struct SearchResults: View {
    @ObservedObject var model: DrawerModel

    var body: some View {
        let results = model.results
        ScrollViewReader { scroll in
            ScrollView(showsIndicators: false) {
                LazyVStack(alignment: .leading, spacing: 2) {
                    ForEach(results) { result in
                        let style = model.spaces.first { $0.id == result.space }.map(model.style)
                        BookmarkRow(mark: result.bookmark, note: result.place, noteColor: style?.color ?? .quiet,
                                    isSelected: model.selection == "result-\(result.id)") { model.open(result.bookmark) }
                            .id("result-\(result.id)")
                    }
                    if results.isEmpty {
                        Text("Nothing matches in any Space. Try fewer letters.")
                            .font(.system(size: 13)).foregroundStyle(Color.quiet).padding(12)
                    }
                }
                .padding(.leading, 12)
                .padding(.trailing, 18)
            }
            .onChange(of: model.selection) { _, selection in
                if let selection { scroll.scrollTo(selection) }
            }
        }
    }
}

// MARK: Rows

/// A row that lights up under the pointer or when chosen with the arrow keys.
private struct RowButton<Label: View>: View {
    var background: Color?
    let isSelected: Bool
    let action: () -> Void
    @ViewBuilder let label: Label
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            label
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(fill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }

    private var fill: Color {
        if isSelected { return .field }
        return background ?? (isHovered ? .hover : .clear)
    }
}

private struct Initial: View {
    let mark: Bookmark
    var body: some View {
        Text(mark.initial)
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(Color.ink)
            .frame(width: 24, height: 24)
            .background(Color(hex: 0x303036), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            .accessibilityHidden(true)
    }
}

private struct FavoriteTile: View {
    let mark: Bookmark
    let style: SpaceStyle
    let isMarked: Bool
    let isSelected: Bool
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Text(mark.initial).font(.system(size: 21, weight: .bold)).foregroundStyle(style.color)
                Text(mark.title).font(.system(size: 11)).foregroundStyle(Color.ink).lineLimit(1).padding(.horizontal, 6)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 70)
            .background(style.color.opacity(isHovered ? 0.28 : 0.18), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(isSelected ? Color.ink : isMarked ? style.color : .clear, lineWidth: 2)
            }
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(mark.host)
        .accessibilityLabel(mark.title)
    }
}

private struct FolderRow: View {
    let folder: Folder
    let isOpen: Bool
    let style: SpaceStyle
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        RowButton(isSelected: isSelected, action: action) {
            HStack(spacing: 12) {
                Image(systemName: isOpen ? "folder.fill" : "folder")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(style.color)
                    .frame(width: 24)
                Text(folder.name).font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.ink).lineLimit(1)
                Spacer(minLength: 8)
                Text("\(folder.allBookmarks.count)").font(.system(size: 13).monospacedDigit()).foregroundStyle(Color.quiet)
            }
            .frame(height: 40)
        }
        .accessibilityLabel("\(folder.name), \(folder.allBookmarks.count) bookmarks")
        .accessibilityValue(isOpen ? "Open" : "Closed")
    }
}

private struct BookmarkRow: View {
    let mark: Bookmark
    var note: String?
    var noteColor = Color.quiet
    var background: Color?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        RowButton(background: background, isSelected: isSelected, action: action) {
            HStack(spacing: 12) {
                Initial(mark: mark)
                VStack(alignment: .leading, spacing: 1) {
                    Text(mark.title).font(.system(size: 14)).foregroundStyle(Color.ink).lineLimit(1)
                    if let note { Text(note).font(.system(size: 11)).foregroundStyle(noteColor) }
                }
            }
            .frame(height: note == nil ? 40 : 48)
        }
        .help(mark.host)
    }
}

private struct LooseRow: View {
    let item: Loose
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        RowButton(isSelected: isSelected, action: action) {
            HStack {
                Text(item.bookmark.title).font(.system(size: 14)).lineLimit(1)
                Spacer(minLength: 8)
                Text(item.age).font(.system(size: 12))
            }
            .foregroundStyle(Color.ink.opacity(item.opacity))
            .frame(height: 38)
        }
        .help(item.bookmark.host)
    }
}
