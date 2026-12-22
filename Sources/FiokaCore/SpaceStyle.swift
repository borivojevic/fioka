import Foundation

/// A Space's color and icon. Raindrop groups have neither, so Fioka picks them and remembers changes.
public struct SpaceStyle: Codable, Hashable, Sendable {
    public var tint: Tint
    public var symbol: String

    public init(tint: Tint, symbol: String) {
        self.tint = tint
        self.symbol = symbol
    }

    public enum Tint: String, Codable, CaseIterable, Sendable {
        case blue, coral, lime, violet, mint, pink, amber, gray

        /// Bright enough to read on the drawer's black.
        public var hex: UInt32 {
            switch self {
            case .blue: 0x8AB8FF
            case .coral: 0xFF9F7D
            case .lime: 0xDBE27A
            case .violet: 0xC5A8FF
            case .mint: 0x86E0C0
            case .pink: 0xFF9CC4
            case .amber: 0xFFC766
            case .gray: 0xC4C7D0
            }
        }
    }

    public static let symbols = [
        "briefcase", "house", "hammer", "book", "star", "heart", "globe", "gamecontroller",
        "fork.knife", "airplane", "paintbrush", "music.note", "cart", "graduationcap", "leaf", "square.grid.2x2",
    ]

    /// Colors go by position. The icon is guessed from the name, in English and Serbian.
    public static func suggested(for name: String, at index: Int) -> SpaceStyle {
        let hints: [(String, [String])] = [
            ("briefcase", ["work", "job", "office", "posao", "hygraph"]),
            ("house", ["home", "personal", "family", "kuca", "porodica", "licno"]),
            ("hammer", ["project", "side", "build", "lab", "projekt", "projekat"]),
            ("book", ["read", "article", "learn", "knjig", "citanje"]),
            ("fork.knife", ["recipe", "food", "cook", "recept", "hrana"]),
            ("airplane", ["travel", "trip", "putovanj"]),
            ("paintbrush", ["design", "inspiration", "dizajn"]),
            ("cart", ["shop", "wishlist", "kupovina"]),
            ("music.note", ["music", "muzika"]),
            ("gamecontroller", ["game", "play", "igre"]),
        ]
        let folded = Library.fold(name)
        let symbol = hints.first { _, words in words.contains { folded.contains($0) } }?.0 ?? "square.grid.2x2"
        return SpaceStyle(tint: Tint.allCases[index % Tint.allCases.count], symbol: symbol)
    }
}
