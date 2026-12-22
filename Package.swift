// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "Fioka",
    platforms: [.macOS(.v14)],
    targets: [
        // Everything that can be tested without a screen: the library, Raindrop, search, gestures, geometry.
        .target(name: "FiokaCore"),
        // The app itself: the drawer, its window, the edge, the hotkey and Settings.
        .executableTarget(name: "Fioka", dependencies: ["FiokaCore"]),
        .testTarget(name: "FiokaCoreTests", dependencies: ["FiokaCore"]),
    ]
)
