# platform-shells Specification

## Purpose
TBD - created by archiving change build-haxe-mymind-client. Update Purpose after archive.
## Requirements
### Requirement: Web build
`bun run build` SHALL produce a static `dist/` (Vite + UnoCSS + compiled
`app.js`) servable from any static host; `bun run dev` SHALL provide watch-mode
Haxe compilation with Vite HMR-driven reload and a dev proxy mapping `/v1` to
`http://localhost:3000` (avoiding CORS locally).

#### Scenario: Cold production build
- **WHEN** `bun run build` runs on a clean checkout after installs
- **THEN** it exits 0 and `dist/` serves the working app against a reachable API

### Requirement: Single embeddable artifact
The compiled bundle SHALL contain no platform-specific logic outside the
`Storage` and `Platform` seams, so a native host (a follow-on minimal Swift
WKWebView shell — not Capacitor) can wrap the identical `dist/` by supplying
its own seam implementations only.

#### Scenario: Host swaps storage
- **WHEN** a host provides an alternative `Storage` implementation
- **THEN** the app builds and runs from the same `app.js` with no other change

### Requirement: Verification gate
`bun run check` SHALL run the Haxe app build, the headless core test suite, and
oxlint over the TS config surface; it MUST exit non-zero on any failure and is
the pre-handoff gate for every task.

#### Scenario: Check gate red
- **WHEN** a core test fails
- **THEN** `bun run check` exits non-zero and the failure names the test

