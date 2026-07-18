# auth-shell Specification

## Purpose
TBD - created by archiving change build-haxe-mymind-client. Update Purpose after archive.
## Requirements
### Requirement: Sign in and sign up
The app SHALL provide signin and signup forms (email + password) against
`/v1/auth/*`, storing the returned JWT (localStorage on web, Capacitor
Preferences on iOS) and routing to the feed; server errors (409 email taken,
401 bad credentials) render inline.

#### Scenario: Successful signin
- **WHEN** valid credentials are submitted
- **THEN** the token is stored, the feed loads, and revisits skip the login screen

### Requirement: Session expiry
On any `SessionExpired` outcome the shell SHALL clear state and show signin with
a non-blaming notice; guest mode remains reachable from the auth screens.

#### Scenario: Expired token on launch
- **WHEN** the app launches with a >30-day-old token
- **THEN** the first 401 routes to signin without a crash or blank screen

### Requirement: App navigation
A header SHALL provide navigation: Everything, Serendipity, Archive, Trash,
Settings, plus the search bar and add button; routing is hash-based and every
route SHALL be directly loadable (no server-side routing requirement).

#### Scenario: Direct route load
- **WHEN** the browser opens `#/archive` cold
- **THEN** the archive view renders after auth check, with active nav state correct

### Requirement: Settings
Settings SHALL offer theme (light/dark/system) and sign-out, and display the
API base URL and app version for support.

#### Scenario: Sign out
- **WHEN** the user signs out
- **THEN** token and cached state clear and the auth screen shows

### Requirement: Archive and trash views
Dedicated routes SHALL list archived (`view=archived`) and deleted
(`view=deleted`) cards with restore affordances, sharing the feed grid and
card components.

#### Scenario: Restore from trash
- **WHEN** the user restores a deleted card
- **THEN** `POST /v1/cards/:id/restore` fires and the card returns to the active feed

