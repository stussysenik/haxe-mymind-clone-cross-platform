# mind-feed Specification

## Purpose
TBD - created by archiving change build-haxe-mymind-client. Update Purpose after archive.
## Requirements
### Requirement: Everything feed
The root route SHALL render the active cards as a masonry grid, newest first,
fetching pages of 50 with a "load more" affordance driven by `total`.

#### Scenario: First load
- **WHEN** an authenticated user opens `#/`
- **THEN** a shimmer skeleton grid shows until the first page resolves, then cards render in masonry order

#### Scenario: Empty mind
- **WHEN** the user has zero active cards
- **THEN** an empty-hero state renders ("Your mind is waiting") with a prominent add affordance

### Requirement: Type-aware card tiles
Card tiles SHALL render per type: image-led tiles when `image_url` is present
(intrinsic aspect via `image_width/height` metadata when available), text tiles
for notes/quotes (serif display title, content excerpt), and link tiles showing
favicon + domain from metadata.

#### Scenario: Link card with verified image
- **WHEN** an article card has `image_url` and `metadata.domain`
- **THEN** the tile shows the image, title, and a domain row with favicon

#### Scenario: Card without image
- **WHEN** a card has no `image_url`
- **THEN** the tile renders as a typographic card — never a broken-image placeholder

### Requirement: Feed filters
Tapping a type chip or tag SHALL filter the feed (client-side over loaded cards,
server-side via `?type`/`?tag` on refetch); an active-filter bar SHALL show
current filters with one-tap clearing.

#### Scenario: Tag filter round trip
- **WHEN** the user taps tag "design" on a card
- **THEN** the feed shows only matching cards and the filter bar shows "design ×"

### Requirement: Enrichment visibility
Cards with `enrichment_status:"pending"` SHALL show a subtle processing
indicator (shimmer + status chip) that resolves in place when enrichment
completes or fails — never a silent spinner.

#### Scenario: Enrichment settles
- **WHEN** a polled card transitions to `done`
- **THEN** the tile updates in place with enriched title/tags/image without a full-feed refresh

