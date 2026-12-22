import AppKit
import FiokaCore
import SwiftUI

/// `Fioka --snapshots <folder>` draws the drawer with the sample bookmarks and saves pictures of it.
/// CI uses it to show what a change looks like without a Mac at hand.
@MainActor
enum Snapshots {
    static func write(to folder: URL) {
        let defaults = UserDefaults(suiteName: "com.borimir.fioka.snapshots")!
        defaults.removePersistentDomain(forName: "com.borimir.fioka.snapshots")
        let model = DrawerModel(defaults: defaults, file: LibraryFile(url: folder.appending(path: "none.json")), library: .sample())
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        let size = CGSize(width: DrawerMetrics.width + DrawerMetrics.overshoot, height: DrawerMetrics.maxHeight + 2 * DrawerMetrics.innerCorner)
        let view = NSHostingView(rootView: DrawerView(model: model).background(Color(hex: 0xC9788A)))
        let window = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: false)
        window.contentView = view

        func save(_ name: String) {
            RunLoop.main.run(until: Date().addingTimeInterval(0.6))
            view.layoutSubtreeIfNeeded()
            guard let image = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
            view.cacheDisplay(in: view.bounds, to: image)
            try? image.representation(using: .png, properties: [:])?.write(to: folder.appending(path: name + ".png"))
        }

        save("closed")
        model.isOpen = true
        for index in model.spaces.indices {
            model.go(to: index)
            save("open-" + model.space.name.lowercased())
        }
        model.query = "ma"
        save("search")
        model.query = "zzz"
        save("search-empty")

        // The drawer halfway out, which is where the shape can go wrong.
        for step in [0.05, 0.2, 0.5, 0.8, 1.06] {
            let shape = DrawerShape(openness: step, handleWidth: DrawerMetrics.handle.width).fill(.black)
                .frame(width: size.width, height: size.height).background(Color(hex: 0xC9788A))
            let renderer = ImageRenderer(content: shape)
            if let image = renderer.cgImage {
                try? NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?
                    .write(to: folder.appending(path: "shape-\(Int(step * 100)).png"))
            }
        }
    }
}
