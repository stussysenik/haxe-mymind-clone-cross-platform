# api-client Specification

## Purpose
TBD - created by archiving change build-haxe-mymind-client. Update Purpose after archive.
## Requirements
### Requirement: Bearer-authenticated /v1 client
The client SHALL implement all endpoints in design.md D4 against a configurable
base URL (`MYMIND_API_URL`), sending `Authorization: Bearer <jwt>` on every
authenticated call and `Content-Type: application/json` on writes.

#### Scenario: Authenticated list fetch
- **WHEN** `Api.listCards(view=Active, limit=50, offset=0)` is called with a stored token
- **THEN** it issues `GET /v1/cards?view=active&limit=50&offset=0` with the bearer header and resolves `{cards, total}` as typed values

### Requirement: Expired-token handling
Any 401 response SHALL clear the stored token and surface a `SessionExpired`
outcome so the shell can route to signin; the failed request is not retried.

#### Scenario: 401 on any endpoint
- **WHEN** the API returns 401 for a card fetch
- **THEN** the token store is emptied and the app transitions to the signin route with a "session expired" notice

### Requirement: Typed error outcomes
API calls SHALL return `Outcome<T, ApiError>` (never throw), where `ApiError`
distinguishes network failure, 4xx with server `{error}` message, and decode
failure.

#### Scenario: Network failure
- **WHEN** the fetch rejects (offline)
- **THEN** the caller receives `Failure(Network)` and the UI can show a retry affordance

### Requirement: Guest (public) surface
The client SHALL support unauthenticated browsing via `/v1/public/feed`,
`/v1/public/search`, and `/v1/public/cards/:id`, treating 404 on the group as
"guest mode unavailable".

#### Scenario: Guest feed
- **WHEN** an unauthenticated user opens the app and chooses "browse as guest"
- **THEN** the public feed renders read-only cards with capture/edit affordances hidden

