# Proposal

## Why

This is Milestone 2, "My bookmarks". My bookmarks are in Raindrop, which has folders but no Spaces. It does have
groups in its sidebar, and its API includes them, so Fioka can add Spaces on top and leave storage and sync alone.

**Done when I can:** open any of my Raindrop bookmarks from the drawer, in the right Space, without opening Raindrop.

## What Changes

- Settings takes a Raindrop test token and keeps it in the keychain.
- Groups become Spaces, collections become folders, favorites become the tiles, Unsorted becomes "Loose".
- A copy on this Mac, so the drawer opens full right away and works offline.

**Out of scope:** changing anything in Raindrop, saving new bookmarks, signing in with OAuth, site icons, importing
Spaces from Arc's old file.

## Capabilities

### New Capabilities
- `raindrop-library`: connecting to Raindrop, how its content maps to Spaces, refreshing and working offline

## Impact

`RaindropClient`, `LibraryFile` and the mapping in `FiokaCore`; `Keychain` and Settings in `Fioka`.
