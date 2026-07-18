# Project Context

## Purpose

A finished, production-grade mymind.com clone — visual "second brain" SaaS — built
**entirely in Haxe**, shipping from one codebase to web and mobile. The project is
also a demonstration: Haxe is underrated for SaaS design engineering, and this repo
is the proof (typed end-to-end, macro-derived reactive models, one compiled artifact
for every platform, a design system that fits in one config file).

Successor to prior attempts (`mymind-clone-web` Next.js, Capacitor iOS shell,
`swift-mymind-clone`, plus nuxt/laravel/fasthtml/redwood/reflex experiments).
This one gets finished: scope is the parity-proven core loop, nothing speculative.

## Tech Stack

- **Language**: Haxe 4.3.7 → JS target (single `app.js` artifact)
- **UI**: coconut.ui + coconut.vdom (reactive vdom over real DOM), coconut.data
  for immutable observable models
- **HTTP**: tink_http-based client (or minimal fetch extern) against the existing
  `mymind-api` backend (Bun + SurrealDB, runs via compose at `~/Desktop/mymind-api`)
- **Styling**: UnoCSS — tachyons-style atomic utilities; the design system lives in
  `uno.config.ts` (theme tokens + semantic shortcuts). No component CSS files.
- **Build**: Vite (dev server + bundling) + UnoCSS plugin; `haxe build.hxml`
  compiles on watch. Bun as JS runtime/package manager.
- **Mobile**: Capacitor shell wrapping the same `dist/` bundle (iOS first).
- **Tests**: utest compiled to JS, run headless under bun/node. Unit tests over
  `core/` only — no browser automation by default.

## Project Conventions

### Code Style

- Haxe formatter + checkstyle (both installed). 2-space indent, `PascalCase` types,
  `camelCase` fields. hxx templates keep markup minimal; class lists are UnoCSS
  utilities/shortcuts, never inline styles.
- Fewest-lines essentialism: no speculative abstraction, no wrapper layers around
  coconut or the API. A view under ~60 lines is the norm.

### Architecture Patterns

- **Two packages, hard boundary**:
  - `src/core/` — DOM-free pure Haxe: models (coconut.data), API client, decoding,
    filter/search logic, sync/auth state machines. Must compile without `js.html.*`
    (enforced by the test build compiling `core` headless).
  - `src/ui/` — coconut views only. Dumb components: render observable state,
    dispatch intents. `UI = f(state)`.
- Immutable data throughout; state transitions are explicit functions in `core`.
- Design tokens/theme changes happen only in `uno.config.ts`.

### Testing Strategy

- Red/green unit tests for every `core` behavior (decoding fixtures from real API
  responses, reducers, filters). `bun run check` = haxe build + tests + oxlint on
  the tiny TS config surface. Browser/E2E only on explicit request.

### Git Workflow

- Atomic commits per task (<100 LOC target), imperative messages. Work happens on
  `main` until first release; OpenSpec change drives the sequence.

## Domain Context

mymind model: a single stream of **cards** (link, article, image, video, note,
quote, product) in a masonry "mind" view; AI-derived tags; **spaces** (saved
filter/collection views); full-text + semantic search; serendipity resurfacing.
No folders, no manual filing — search and tags are the organizing principle.
Backend (`mymind-api`) already implements storage, auth, enrichment, and AI
features; this repo is a pure client.

## Important Constraints

- Backend is consumed as-is — no API changes belong to this project.
- One Haxe codebase; platform shells contain no app logic.
- Token/LOC essentialism: the entire client should read as a small codebase.

## External Dependencies

- `mymind-api` at `~/Desktop/mymind-api` (compose up; see its OPERATIONS.md).
- haxelibs: coconut.ui, coconut.data, coconut.vdom, tink_core (+ transitive tink),
  utest (pinned in `haxe_libraries`/lix or install list in README).
- npm: vite, unocss, @capacitor/core+ios (mobile phase only).
