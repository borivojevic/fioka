# Fioka roadmap

High-level status. Detail lives in `openspec/changes/` (active) and `openspec/changes/archive/` (done).

Status values: Not started · In progress · Done

| # | Milestone | Done when I can… | Status | OpenSpec change |
|---|-----------|------------------|--------|-----------------|
| 1 | The drawer | Push the pointer against the edge or press ⌃⌥F and enjoy watching the drawer open. | In progress: built, waiting for my demo | [m1-the-drawer](openspec/changes/m1-the-drawer/) |
| 2 | My bookmarks | Open any of my Raindrop bookmarks from the drawer, in the right Space, without opening Raindrop. | In progress: built, waiting for my demo | [m2-my-bookmarks](openspec/changes/m2-my-bookmarks/) |
| 3 | Use it for real | Use it for two weeks and know what's missing, before adding anything. | Not started | — |
| 4 | The Arc feeling | Choose from what those two weeks show: site icons, a browser or profile per Space, saving by dropping a link, live tabs. | Not started | — |
| 5 | Signed release | Download Fioka from fioka.borimir.com on another Mac and open it without a warning. | Not started | — |

Milestone 5 needs an Apple Developer account for signing and notarizing. Until then, GitHub releases carry an app that
macOS blocks until you allow it.

## Log

Short notes at each checkpoint: what I tried, what I learned, what's next.

- 2026-12-22 — Idea, clickable mockup and name in one morning. Repo created, OpenSpec initialized.
- 2026-12-22 — M1 and M2 built. There was no Mac at hand, so GitHub's Mac used the app like a person would: the edge, ⌃⌥F, search, swiping, clicking away, and typing in another app while the drawer opens and after it closes. All of it works. Lost letters in that last check turned out to be the fake keyboard still holding ⌃⌥. Not yet tried by hand, and Raindrop only against made-up answers. The website is built in `fioka-website`. Next: the M1 demo on my Mac, then connect Raindrop.
