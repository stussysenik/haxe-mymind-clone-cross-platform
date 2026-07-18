# search-and-spaces Specification

## Purpose
TBD - created by archiving change build-haxe-mymind-client. Update Purpose after archive.
## Requirements
### Requirement: Search
A persistent search bar SHALL query `GET /v1/search?q=` (debounced 300ms, min 1
char), rendering results as the feed grid with exact matches (per `exact_ids`)
pinned first and semantic hits showing their relevance subtly. Esc clears back
to the unfiltered feed.

#### Scenario: Mixed results
- **WHEN** the user searches "brutalism"
- **THEN** substring matches render first, followed by semantic neighbors, in one masonry grid

#### Scenario: No results
- **WHEN** the search returns zero cards
- **THEN** a context-aware empty state renders ("No matches for 'brutalism'")

### Requirement: Client-side spaces
Users SHALL create named spaces (saved filters: type/tags/query) persisted to
`localStorage("mymind-spaces")`; a spaces row/menu applies a space as the active
feed filter. Deleting a space never touches cards. The space model SHALL match
the server table shape (`name, query, is_smart`) for a future server swap.

#### Scenario: Create space from a filter
- **WHEN** the user has an active filter and chooses "Save as space" named "Design"
- **THEN** the space persists across reloads and one tap re-applies the filter

### Requirement: Serendipity
A serendipity route SHALL present one random card at a time (shuffled
client-side from fetched pages), with next/previous via arrow keys and swipe,
and a reshuffle affordance.

#### Scenario: Random walk
- **WHEN** the user opens `#/serendipity` and presses the right arrow
- **THEN** a different card renders full-focus, with no repeats until the shuffled set is exhausted

