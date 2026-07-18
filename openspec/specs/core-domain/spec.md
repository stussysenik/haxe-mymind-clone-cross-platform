# core-domain Specification

## Purpose
TBD - created by archiving change build-haxe-mymind-client. Update Purpose after archive.
## Requirements
### Requirement: Typed card model
`src/core/` SHALL define a `Card` type matching the mymind-api wire shape (id,
userId, type, optional title/content/url/imageUrl, tags, metadata, dupeCount,
enrichmentStatus, timestamps, optional score) with `CardType` as an enum
abstract over the nine server values, and decoding SHALL tolerate absent
optional fields.

#### Scenario: Decode a minimal note card
- **WHEN** a JSON card with only `id, user_id, type:"note", tags:[], metadata:{}, created_at, updated_at, enrichment_status` is decoded
- **THEN** decoding succeeds and optional fields are `None`/null-safe, with no runtime exception

#### Scenario: Unknown card type degrades gracefully
- **WHEN** a card arrives with a type string not in the known nine
- **THEN** it decodes to a fallback type and still renders as a generic card (never crashes the feed)

### Requirement: DOM-free core
The `core` package SHALL NOT reference `js.html.*` or `js.Browser`; the headless
test build (`tests.hxml`, no coconut.vdom) MUST fail to compile if it does.

#### Scenario: Headless compile gate
- **WHEN** `haxe tests.hxml` runs
- **THEN** it compiles core + tests to a Node-runnable JS file with zero DOM dependencies

### Requirement: App state model
An `AppModel` (coconut.data) SHALL hold auth state, card collections per view
(active/archived/deleted), active filters (type, tag, space, search query), and
route; all mutations SHALL go through explicit transition functions.

#### Scenario: Archive transition updates both collections
- **WHEN** `archiveCard(id)` succeeds against the API
- **THEN** the card leaves the active collection and appears in archived, without a full refetch

### Requirement: Filter logic
Core SHALL provide pure functions filtering a card list by type, tag, and space
definition (combined AND semantics), unit-tested over fixture data.

#### Scenario: Combined type and tag filter
- **WHEN** filtering fixtures by `type=article` and `tag=design`
- **THEN** only cards satisfying both are returned, order preserved

