# bookmark-search

## ADDED Requirements

### Requirement: Finds bookmarks in every Space
Search SHALL cover titles and addresses in all Spaces and unsorted bookmarks, ignore case and accents, and show which Space each result is in. Every word SHALL have to match.

#### Scenario: Accents
- **WHEN** I type "saric"
- **THEN** a bookmark titled "Šarić" is found

#### Scenario: Nothing found
- **WHEN** nothing matches
- **THEN** the drawer says so and suggests fewer letters

### Requirement: Opens the result
↑ and ↓ SHALL move through the results and Return SHALL open the chosen one in the default browser. Only `http` and `https` addresses SHALL be opened.

#### Scenario: Without the mouse
- **WHEN** I press ⌃⌥F, type and press Return
- **THEN** the best match opens and the drawer closes
