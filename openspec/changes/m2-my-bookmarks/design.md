# Design

## Decisions

### 1. A test token, not OAuth
Raindrop's test token gives access to my own account and, per its docs, doesn't expire like OAuth tokens do. OAuth
needs a client secret, which can't be kept secret inside an app. *Revisit* if other people ever use Fioka.

### 2. Read everything, then swap
`GET /user` gives the groups and their order, `/collections` and `/collections/childrens` the folders, and
`/raindrops/0` every bookmark, 50 at a time. The library is replaced only when all of it has arrived. The client
only has a GET.
- The limit is 120 requests a minute. On a 429 it waits until the time Raindrop gives, twice at most.
- An entry that can't be read is skipped, so one odd bookmark doesn't lose the rest.

### 3. A Space's identity is its group's name
Groups have no ID. Renaming one in Raindrop resets its color and icon.

### 4. Unsorted belongs to every Space
Those bookmarks have no group. They're shown in each Space for a week. Later they're still in Raindrop and in search.

### 5. Only web addresses
Bookmarks come from the network, so anything other than `http` and `https` is left out and never opened.

## Risks / Trade-offs

- **[Thousands of bookmarks take a while the first time]** → 3,000 are about 60 requests. Later starts use the copy.
- **[Without a real signature, macOS may ask for the keychain again after each build]** → choose Always Allow.
  Goes away with Milestone 5.
- **[The copy is a plain file]** → it holds bookmarks, never the token, and is deleted on Disconnect.
