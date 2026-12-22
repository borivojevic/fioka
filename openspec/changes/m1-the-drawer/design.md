# Design

## Context

The clickable mockup set the look: pure black panel, curves into the bezel, color only in text, tiles and icons.
Arcmark (MIT) was the inspiration. It attaches a sidebar to a browser window and stores its own bookmarks, and
those are the two parts Fioka does differently, so this is a new app and not a fork. No Arcmark code is used.

## Decisions

### 1. The shape grows, it doesn't slide
`DrawerShape` is one path from the handle (openness 0) to the drawer (1). Width, height and corners all come from
that number, and a spring animates it. The height runs ahead of the width, so it reads as something opening.
*Alternative:* slide a finished panel in from outside, as in the mockup. Simpler, but it looks like any sidebar.

### 2. One panel that is always there
A borderless, non-activating `NSPanel` at the status bar level, shown on every desktop and over full screen apps.
Closed, it ignores the mouse completely and only draws the handle. Its frame never animates, so nothing can lag.

### 3. The edge doesn't take the keyboard
Opened by the edge, the panel stays non-key: brushing the edge while typing must not lose keystrokes. The shortcut
makes it key and puts the cursor in search. The app never becomes active, so the front app stays in front.

### 4. No permissions
Global mouse monitors and a Carbon hotkey both work without Accessibility access. ⌃⌥Space was avoided because
macOS uses it to switch keyboard layouts.

### 5. When it closes
- Opened by the edge: when the pointer leaves for 0.35 s, unless a menu is open or I'm searching.
- Always: a click elsewhere, Esc, the shortcut, or opening a bookmark.

### 6. Swipes are tracked by hand
`SwipeTracker` decides sideways or vertical from how a scroll starts, so lists still scroll. The Spaces follow the
fingers, then settle.

### 7. An edge between two screens doesn't count
The pointer passes through it on its way to the other screen, so only an outer edge opens the drawer.

## Risks / Trade-offs

- **[The drawer opens by accident]** → a 0.12 s wait at the edge, and a switch to turn the edge off.
- **[Black panel on a screen without a black bezel]** → the curves still work, but it's made for a MacBook.
- **[A panel that stays on screen keeps the keyboard after closing]** → it's taken off and put back 0.3 s later.
  Keys pressed in between are dropped.
