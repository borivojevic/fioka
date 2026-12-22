# Proposal

## Why

This is Milestone 1, "The drawer". I miss Arc's sidebar, and the apps that bring it back dock a sidebar next to
the browser. I want something that isn't there until I need it: a black panel that grows out of the screen's
bezel. That feeling is the reason to build my own, and the hardest part to get right, so it comes first.

**Done when I can:** push the pointer against the left edge, or press ⌃⌥F, and enjoy watching the drawer open.
If it doesn't feel great, stop here.

## What Changes

- A native Mac app with no Dock icon and no main window.
- The drawer opens from a small handle on the left edge, by pointer or shortcut, on any screen.
- Three sample Spaces with favorites, folders and loose bookmarks. Swiping, arrow keys or ⌘ and a number
  switch between them.
- Search across every Space.

**Out of scope:** real bookmarks (Milestone 2), saving or editing, live tabs, site icons, signing for other Macs.

## Capabilities

### New Capabilities
- `edge-drawer`: opening, closing and the look of the drawer at the edge of the screen
- `spaces`: what a Space holds, moving between Spaces, and how each one looks
- `bookmark-search`: finding a bookmark in any Space and opening it

## Impact

New app: `Sources/Fioka`, `Sources/FiokaCore`, build scripts and CI on a Mac.
