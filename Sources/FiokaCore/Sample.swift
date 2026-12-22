import Foundation

extension Library {
    /// What the drawer holds until Raindrop is connected.
    public static func sample(now: Date = Date()) -> Library {
        var nextID = 0
        func id() -> Int { nextID -= 1; return nextID } // negative, so they never clash with Raindrop's
        func mark(_ title: String, _ address: String, daysAgo: Double? = nil) -> Bookmark {
            Bookmark(id: id(), title: title, url: URL(string: "https://" + address)!,
                     added: daysAgo.map { now.addingTimeInterval(-$0 * 86_400) })
        }
        func folder(_ name: String, _ bookmarks: [Bookmark]) -> Folder { Folder(id: id(), name: name, bookmarks: bookmarks) }

        return Library(
            spaces: [
                Space(id: "Work", name: "Work",
                      favorites: [mark("Linear", "linear.app"), mark("Notion", "www.notion.so"),
                                  mark("GitHub", "github.com"), mark("Figma", "www.figma.com")],
                      folders: [
                          folder("Planning", [mark("Shape Up", "basecamp.com/shapeup"),
                                              mark("Linear Method", "linear.app/method"),
                                              mark("Staff Engineer", "staffeng.com")]),
                          folder("Docs", [mark("GraphQL spec", "spec.graphql.org"),
                                          mark("MDN Web Docs", "developer.mozilla.org"),
                                          mark("Cloudflare docs", "developers.cloudflare.com")]),
                      ]),
                Space(id: "Home", name: "Home",
                      favorites: [mark("Mail", "mail.google.com"), mark("Maps", "maps.google.com"),
                                  mark("Photos", "photos.google.com"), mark("YouTube", "www.youtube.com")],
                      folders: [
                          folder("Recipes", [mark("Serious Eats", "www.seriouseats.com"),
                                             mark("King Arthur Baking", "www.kingarthurbaking.com"),
                                             mark("BBC Good Food", "www.bbcgoodfood.com")]),
                          folder("Travel", [mark("The Man in Seat 61", "www.seat61.com"),
                                            mark("Wikivoyage", "en.wikivoyage.org")]),
                      ]),
                Space(id: "Projects", name: "Projects",
                      favorites: [mark("Claude", "claude.ai"), mark("Raindrop", "app.raindrop.io"),
                                  mark("Swift", "www.swift.org"), mark("Astro", "astro.build")],
                      folders: [
                          folder("Fioka", [mark("Arcmark", "github.com/Geek-1001/arcmark"),
                                           mark("Raindrop API", "developer.raindrop.io"),
                                           mark("Mac design guidelines", "developer.apple.com/design")]),
                          folder("Inspiration", [mark("Mobbin", "mobbin.com"), mark("Godly", "godly.website")]),
                      ]),
            ],
            unsorted: [mark("Animating with springs", "developer.apple.com/documentation/swiftui/spring", daysAgo: 0.2),
                       mark("Sparkle", "sparkle-project.org", daysAgo: 5.1)]
        )
    }
}
