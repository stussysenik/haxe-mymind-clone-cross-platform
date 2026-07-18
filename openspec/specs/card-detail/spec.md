# card-detail Specification

## Purpose
TBD - created by archiving change build-haxe-mymind-client. Update Purpose after archive.
## Requirements
### Requirement: Detail overlay
Opening a card SHALL present a full-screen overlay (route `#/card/:id`) showing
the full media/content, title, source domain link, tags, and timestamps; Esc or
backdrop click returns to the previous view preserving scroll position.

#### Scenario: Deep link
- **WHEN** the app loads directly at `#/card/abc123`
- **THEN** the card is fetched and the overlay renders over the feed

### Requirement: Inline editing
Title, content/note, and tags SHALL be editable in place; edits save via
`PATCH /v1/cards/:id` on blur/confirm with optimistic UI and rollback on error.
Tag editing supports add and remove; the full resulting `tags` array is sent.

#### Scenario: Retag
- **WHEN** the user removes tag "misc" and adds "typography"
- **THEN** one PATCH carries the final tags array and chips update optimistically

### Requirement: Similar minds
The detail view SHALL show up to 8 similar cards from
`GET /v1/cards/:id/similar`, each navigable; the section hides when empty or
while the source card is unenriched.

#### Scenario: Similar navigation
- **WHEN** the user taps a similar card
- **THEN** the overlay swaps to that card and its own similars load

### Requirement: Lifecycle actions
The detail view SHALL expose archive, delete (soft), and — in archive/trash
contexts — restore and permanent-hide affordances mapped to the API lifecycle
endpoints, each closing or updating the overlay optimistically.

#### Scenario: Delete from detail
- **WHEN** the user deletes an active card
- **THEN** `DELETE /v1/cards/:id` is sent, the overlay closes, and the card moves to trash

