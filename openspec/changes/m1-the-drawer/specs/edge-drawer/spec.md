# edge-drawer

## ADDED Requirements

### Requirement: Opens from the left edge
The drawer SHALL open when the pointer rests against the left edge of a screen, level with the drawer, and when ⌃⌥F is pressed in any app. An edge shared with another screen SHALL NOT open it.

#### Scenario: Pushing against the edge
- **WHEN** the pointer stays at the left edge for a moment
- **THEN** the drawer opens on that screen

#### Scenario: Passing to another screen
- **GIVEN** a second screen to the left
- **WHEN** the pointer crosses the shared edge
- **THEN** the drawer stays closed

### Requirement: Looks like part of the bezel
The drawer SHALL be pure black and meet the edge with curves while it opens, closes and rests. Closed, only a small handle SHALL remain, which can be turned off.

#### Scenario: Reduce Motion
- **WHEN** Reduce Motion is on in macOS
- **THEN** the drawer opens and closes without animation

### Requirement: Doesn't interrupt
Opening by the edge SHALL leave the keyboard with the app in front. Closed, the drawer SHALL let every click through.

#### Scenario: Typing while it opens
- **WHEN** the drawer opens by the edge while I type in another app
- **THEN** every letter goes to that app

### Requirement: Closes by itself
The drawer SHALL close on Esc, on ⌃⌥F, on a click elsewhere and when a bookmark is opened. Opened by the edge, it SHALL also close when the pointer leaves, unless I'm searching or a menu is open.

#### Scenario: Pointer leaves
- **GIVEN** the drawer was opened by the edge
- **WHEN** the pointer moves away from it
- **THEN** it closes after a short wait
