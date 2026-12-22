# 🗄️ Fioka

A drawer for your bookmarks at the edge of your Mac's screen. Push the pointer against the left edge and a
black panel grows out of the bezel, with your Raindrop bookmarks sorted into Spaces. *Fioka* is Serbian for
drawer.

- Roadmap and status: [ROADMAP.md](ROADMAP.md)
- Specs and changes: [openspec/](openspec/) ([OpenSpec](https://github.com/Fission-AI/OpenSpec))

![The drawer open on the Work Space](notes/drawer.png)

## Status: Milestones 1 and 2 built, not yet tried by hand

## Run it

Needs macOS 14 or newer and Xcode 16 or newer (or its command line tools).

```bash
scripts/run.sh
```

This builds `build/Fioka.app`, starts it and opens the drawer. To keep it, drag the app to Applications.
There's no Dock icon: quit from the gear at the bottom of the drawer.

No Xcode? Every CI run on GitHub attaches a built `Fioka` app. macOS blocks it the first time because it isn't
signed yet: allow it under System Settings → Privacy & Security.

## Using it

| | |
| --- | --- |
| Open | Rest the pointer on the left edge, or press ⌃⌥F |
| Close | Move away, click elsewhere, press Esc or ⌃⌥F |
| Switch Spaces | Swipe with two fingers, ← →, or ⌘1 to ⌘9 |
| Find and open | Type, then ↑ ↓ and Return. Search covers every Space |
| Change a Space's color or icon | Right-click it at the bottom |

Opened by the edge, the drawer doesn't take the keyboard, so you can keep typing in another app.

## Connect Raindrop

Until you do, the drawer shows sample bookmarks.

1. In [Raindrop's integration settings](https://app.raindrop.io/settings/integrations), create an app under
   **For Developers**, open it and copy its **test token**.
2. In Fioka, choose the gear → **Settings…** and paste it.

| In Raindrop | In Fioka |
| --- | --- |
| Group | Space |
| Collection, nested ones too | Folder |
| Favorite | Icon at the top of its Space (up to 8) |
| Unsorted | "Loose" in every Space for a week, then only in search |

Fioka only reads. It refreshes when it starts, and when you open the drawer if the last refresh is more than
five minutes old. It keeps a copy in `~/Library/Application Support/Fioka/library.json`, so it also works offline.

## How it works

```
pointer at the edge / ⌃⌥F -> DrawerController opens the panel -> DrawerShape springs from handle to drawer
Raindrop -> RaindropClient (GET only) -> Library -> library.json + DrawerModel -> DrawerView
```

- `Sources/FiokaCore/`: everything that can be tested without a screen. The library, reading Raindrop, search,
  swipes, and where the drawer goes on the screen.
- `Sources/Fioka/`: the app. `DrawerController` owns the window, the edge, the keys and swipes. `DrawerShape` is
  the black silhouette, and the only thing that animates its size.
- No permissions needed: watching the pointer and registering one shortcut work without Accessibility access.

## Tests

```bash
swift test
```

CI also draws the drawer in every state, then starts the app on a Mac desktop and uses it: pushes the edge, presses
⌃⌥F, searches, swipes, clicks away and types in another app (`scripts/try-it.swift`). The latest pictures are on the
[`pictures`](../../tree/pictures) branch.
