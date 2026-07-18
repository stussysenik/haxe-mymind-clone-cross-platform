# capture Specification

## Purpose
TBD - created by archiving change build-haxe-mymind-client. Update Purpose after archive.
## Requirements
### Requirement: Smart add modal
A modal (opened by a floating add button and Cmd/Ctrl+A) SHALL auto-detect
input: a URL becomes a link save (`type` inferred server-side via enrichment,
sent as `article`), an image URL (extension or content-type heuristic) becomes
`type:"image"` with `image_url`, and any other text becomes `type:"note"` with
`content`. Cmd/Ctrl+Enter saves, Esc closes.

#### Scenario: URL paste
- **WHEN** the user pastes `https://example.com/essay` and confirms
- **THEN** `POST /v1/cards` is sent with `{type:"article", url}` and the modal closes immediately

#### Scenario: Note capture
- **WHEN** the user types free text with no URL
- **THEN** the save posts `{type:"note", content}` and the note appears at the top of the feed

### Requirement: Optimistic save
On save the card SHALL appear in the feed instantly (temporary id, pending
style) before the POST resolves; on success the temporary card is replaced by
the server card; on failure it is removed and an error toast with retry shows.

#### Scenario: Failed save rolls back
- **WHEN** the POST fails with a network error
- **THEN** the optimistic tile disappears and a retry toast appears; retrying re-posts the same payload

### Requirement: Enrichment polling
After a successful save the client SHALL poll `GET /v1/cards/:id` every 2s (cap
60s) while `enrichment_status` is `pending`, updating the card in place; polling
stops on `done`, `failed`, or timeout.

#### Scenario: Poll until done
- **WHEN** enrichment completes server-side on the third poll
- **THEN** the card shows enriched title/tags and polling for that card stops

