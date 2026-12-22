# raindrop-library

## ADDED Requirements

### Requirement: Connects with a token kept in the keychain
Fioka SHALL connect with a Raindrop test token pasted in Settings. The token SHALL be stored only in the Mac's keychain and sent only to `api.raindrop.io`.

#### Scenario: Wrong token
- **WHEN** Raindrop rejects the token
- **THEN** Fioka says so and how to fix it, and keeps showing what it has

#### Scenario: Disconnecting
- **WHEN** I choose Disconnect
- **THEN** the token and the copy of my bookmarks are deleted from this Mac

### Requirement: Groups become Spaces
Each Raindrop group SHALL be a Space, in Raindrop's order. Its collections SHALL be folders, nested as in Raindrop, and favorites anywhere inside SHALL be its tiles, up to eight.

#### Scenario: A collection in no group
- **WHEN** a collection isn't in any group
- **THEN** it's shown in the first Space

### Requirement: Never changes Raindrop
Fioka SHALL only read from Raindrop.

#### Scenario: Any use
- **WHEN** Fioka talks to Raindrop
- **THEN** every request is a GET

### Requirement: Works offline
Fioka SHALL keep a copy of the library on this Mac and show it right away when it starts.

#### Scenario: No connection
- **WHEN** Raindrop can't be reached
- **THEN** the drawer shows the copy and says it couldn't refresh
