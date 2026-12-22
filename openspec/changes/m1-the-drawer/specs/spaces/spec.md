# spaces

## ADDED Requirements

### Requirement: What a Space shows
A Space SHALL show its favorites as tiles, then its folders, then bookmarks saved in the last week that aren't in any folder. Those SHALL fade as they get older and stay readable.

#### Scenario: Opening a folder
- **WHEN** I click a folder
- **THEN** what's inside appears below it, and it's still open the next time Fioka starts

### Requirement: Moving between Spaces
Spaces SHALL follow a two-finger swipe and settle on the nearest one. ← and →, ⌘1 to ⌘9 and the icons at the bottom SHALL also switch.

#### Scenario: Scrolling a list
- **WHEN** a scroll starts up or down
- **THEN** the list scrolls and the Space doesn't change

### Requirement: Each Space has its look
A Space SHALL have a color and an icon, picked automatically and changeable by right-clicking it. The color SHALL show in text, tiles and icons, and never tint the drawer.

#### Scenario: Changing the color
- **WHEN** I pick another color for a Space
- **THEN** it changes right away and is kept after a restart
