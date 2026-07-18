# platform-shells

## ADDED Requirements

### Requirement: Web build
`bun run build` SHALL produce a static `dist/` (Vite + UnoCSS + compiled
`app.js`) servable from any static host; `bun run dev` SHALL provide watch-mode
Haxe compilation with Vite HMR-driven reload and a dev proxy mapping `/v1` to
`http://localhost:3000` (avoiding CORS locally).

#### Scenario: Cold production build
- **WHEN** `bun run build` runs on a clean checkout after installs
- **THEN** it exits 0 and `dist/` serves the working app against a reachable API

### Requirement: Single artifact across platforms
The iOS shell SHALL wrap the identical `dist/` bundle via Capacitor (appId
`com.mymind.haxe`, webDir `dist`), containing no app logic beyond token storage
via Preferences; the API base URL is the deployed HTTPS endpoint.

#### Scenario: iOS parity
- **WHEN** the same commit is built for web and iOS
- **THEN** both render the same UI and feature set from the same `app.js`

### Requirement: Verification gate
`bun run check` SHALL run the Haxe app build, the headless core test suite, and
oxlint over the TS config surface; it MUST exit non-zero on any failure and is
the pre-handoff gate for every task.

#### Scenario: Check gate red
- **WHEN** a core test fails
- **THEN** `bun run check` exits non-zero and the failure names the test
