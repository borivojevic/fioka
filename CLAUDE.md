# Fioka

Personal project: a native Mac app that keeps my bookmarks in a drawer at the edge of the screen, organized
in Spaces the way Arc did it. Read `openspec/config.yaml` for product context and constraints, and
`ROADMAP.md` for where we are.

## Commands

- `scripts/run.sh`: build `build/Fioka.app`, restart it and open the drawer
- `swift test`: test everything in `FiokaCore`
- `build/Fioka.app/Contents/MacOS/Fioka --snapshots build/pictures`: draw the drawer without opening it.
  Look at these pictures after any change to how it looks. CI attaches them to every run.

- `scripts/try-it.swift`: uses the running app like a person would and checks the screen. It takes over the pointer
  and keyboard, so leave it to CI.

## Workflow (OpenSpec)

- One OpenSpec change per milestone (or smaller slice of one). Name changes `mN-<short-name>`.
- Flow: `/openspec-propose` → review → `/openspec-apply-change` → try the demo → `/openspec-archive-change`.
- `tasks.md` checkboxes are the detailed progress record. Keep them current as work lands. A task that says
  "on my Mac" is only done once I've tried it by hand.
- When a milestone's status changes, update `ROADMAP.md` (Status, change link, one log line).

## Principles

- How the drawer feels comes first. If a feature makes it slower to open or busier to look at, it doesn't go in.
- Small steps with visible results; build each part just far enough for the next demo.
- Logic that doesn't need a screen goes in `FiokaCore`, with a test.
- No dependencies. AppKit for the window, SwiftUI for what's in it.
- Fioka talks to Raindrop and nothing else, and only reads. The token lives in the keychain, never in a file.
