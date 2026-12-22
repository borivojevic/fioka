# Tasks

## 1. The app

- [x] 1.1 Package with `FiokaCore`, `Fioka` and tests; `scripts/build-app.sh` makes a signed (ad hoc) `Fioka.app` with an icon. Verify in CI.
- [x] 1.2 App with no Dock icon, an Edit menu so ⌘V works, and a Settings window.

## 2. The drawer

- [x] 2.1 `DrawerShape` from handle to drawer. Verify with the `shape-*.png` pictures.
- [x] 2.2 The panel, its place on the screen and closing rules. Verify the place with unit tests and CI's desktop picture.
- [x] 2.3 The edge and ⌃⌥F. Verify the edge's rules with unit tests.
- [x] 2.4 Spaces with sample bookmarks, swiping, arrow keys and ⌘1 to ⌘9. Verify `SwipeTracker` with unit tests.
- [x] 2.5 Search. Verify with unit tests and the `search*.png` pictures.
- [x] 2.6 Reduce Motion turns the springs off.

## 3. On my Mac

- [ ] 3.1 Open and close by edge, handle, shortcut, Esc and clicking elsewhere, in a normal desktop and over a full screen app.
- [ ] 3.2 Swipe between Spaces with the trackpad; scroll a long list without switching.
- [ ] 3.3 Keep typing in another app while the drawer opens by the edge: no letters lost.
- [ ] 3.4 With a second screen on the left, the shared edge doesn't open it.
- [ ] 3.5 Demo: use it for a day. Does it feel good? Tune the spring (`DrawerController.open`), the wait at the edge and the size (`DrawerMetrics`). Write what I learned in `notes/m1-the-drawer.md`.
