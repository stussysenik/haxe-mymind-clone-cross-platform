# Design: build-haxe-mymind-client

## Context

Greenfield repo. The backend (`~/Desktop/mymind-api`, Elysia on Bun + SurrealDB)
is live and consumed as-is over HTTPS; its OpenAPI 3.1 contract is served at
`GET /openapi/json`. Seven prior frontends establish what works (masonry feed,
optimistic capture, enrichment polling, the warm paper/dark-navy palette) and
what kept failing (graph churn, media-fidelity regressions, WebView share
extensions, per-frontend data layers). Implementer: an AI agent (Opus) with this
document as the primary reference — decisions below are therefore concrete and
pinned, with a known-good component pattern inline.

## Goals / Non-Goals

**Goals:**
- One Haxe codebase → one `app.js` → web (Vite) and iOS (Capacitor shell).
- Finish the parity-proven core loop; every screen has loading/empty/error states.
- Design system = one `uno.config.ts`; views carry only utility/shortcut classes.
- `src/core/` compiles and tests headless (no `js.html.*`) — the Haxe showcase:
  typed models, immutable observables, exhaustive enum matching on card types.
- Cheap verification: utest red/green over core; no browser automation.

**Non-Goals:**
- Knowledge graph, weave UI, extensions, offline queue, import/export, WebGPU,
  in-browser AI, iOS share extension, payments. Backend changes of any kind.

## Decisions

### D1 — UI stack: coconut.ui + coconut.vdom + coconut.data (Haxe → JS)
Rationale: coconut.data models are immutable observables derived by macros —
literally `UI = f(state)` with compile-time checking; coconut.vdom renders real
DOM so UnoCSS utility classes apply directly. Alternatives: HaxeUI (own styling
system, fights UnoCSS, dated look); Kha/Heaps (game engines, wrong medium);
hand-rolled vdom (reinvention). Haxe 4.3.7 via haxelib (already installed:
utest 1.13.2, formatter, checkstyle). Install: `haxelib install coconut.ui`,
`coconut.vdom`, `coconut.data`, `tink_core` — record resolved versions in
`.haxelib`-local repo (`haxelib newrepo`) so the project pins itself.

Known-good component pattern (the template for every view):

```haxe
// src/ui/CardTile.hx
package ui;
import core.Model;

class CardTile extends coconut.ui.View {
  @:attribute var card:Card;
  @:attribute var onOpen:Card->Void;
  function render() '
    <article class="card" onclick={onOpen(card)}>
      <if {card.imageUrl != null}>
        <img class="card-img" src={card.imageUrl} loading="lazy"/>
      </if>
      <div class="pa3">
        <h3 class="card-title">{card.displayTitle()}</h3>
        <div class="chips"><for {t in card.tags}><span class="chip">{t}</span></for></div>
      </div>
    </article>
  ';
}
```

State lives in one `AppModel` (coconut.data `Model`) in `core/`, holding auth
state, card list, filters, and route; views observe it and call its transitions.

### D2 — Design system: UnoCSS presetUno + theme + shortcuts (tachyons vocabulary)
`uno.config.ts` is the entire design system (~120 lines):
- **Theme tokens** (carried over from `mymind-clone-web`'s proven palette):
  light bg `#F7F6F3` / secondary `#EFEEEB` / card `#FFFFFF` / fg `#2D2D2D` /
  muted `#6B6B6B`; dark bg `#0B1020` / secondary `#121A2B` / card `#151D31` /
  fg `#F5EFE5` / muted `#9AA5BD`; accent `#FF6B4A` (hover `#E35332`); riso tag
  palette teal `#00A99D` pink `#FF48B0` blue `#2B579A` purple `#9D7AD2` yellow
  `#FFE800`. Radius 6/10/14/18px. Fonts: `Libre Baskerville` (display serif),
  `Inter` (UI sans).
- **Shortcuts** (semantic layer): `card`, `card-img`, `card-title`, `chip`,
  `btn`, `btn-accent`, `input`, `modal`, `backdrop`, `masonry` (CSS columns:
  `columns-1 sm:columns-2 lg:columns-3 xl:columns-4 gap-4`, children
  `break-inside-avoid`), `empty-hero`, `shimmer`.
- Tachyons-style spacing utilities (`pa3`, `mt2`…) via presetUno's defaults —
  content pipeline configured to scan `src/**/*.hx` (class names are string
  literals in hxx templates, extraction works).
- Dark mode: class-based (`dark` on `<html>`), toggled in settings, persisted
  to `localStorage("mymind-theme")`.
Alternative considered: hand-written tachyons CSS — rejected; UnoCSS generates
only what's used and keeps tokens/theme/shortcuts in one typed file.

### D3 — Layering: `core/` is DOM-free and enforced
- `src/core/`: `Model.hx` (Card, CardType enum abstract, Space, AuthState),
  `Api.hx` (client), `Decode.hx` (JSON → typed, tolerant of absent optionals),
  `Filters.hx` (type/tag/space filtering, client search helpers), `AppModel.hx`.
- `src/ui/`: views + `Main.hx` bootstrap + a tiny hash router (`#/`, `#/login`,
  `#/serendipity`, `#/archive`, `#/trash`, `#/settings`, `#/card/:id`).
- Enforcement: `tests.hxml` compiles `core` + tests for Node **without**
  `-lib coconut.vdom`; any DOM import in core breaks the test build.
- HTTP: a ~30-line `core/Http.hx` abstraction (`request(method, url, ?body,
  ?token):Promise<Outcome<String,ApiError>>`) implemented over `js.Browser.fetch`
  in the app build and a stub/mocked implementation in tests. tink_web codegen
  rejected as over-machinery; the surface is 15 endpoints.

### D4 — API contract (from the live backend; fixtures captured at build time)
Base URL from `MYMIND_API_URL` (Vite define / Capacitor config; default
`http://localhost:3000`). All under `/v1`, bearer JWT (30d, no refresh — on 401
drop token and route to signin).

| Endpoint | Use in client |
|---|---|
| POST `/v1/auth/signup` / `signin` `{email,password}` → `{token}` | auth-shell |
| GET `/v1/cards?view=active\|archived\|deleted&type&tag&limit&offset` → `{cards,total}` | feed, archive, trash |
| POST `/v1/cards` `{type,url?,title?,content?,image_url?}` → `Card` (`enrichment_status:"pending"`) | capture |
| GET `/v1/cards/:id` | detail + enrichment polling |
| PATCH `/v1/cards/:id` `{title?,content?,tags?}` | edit |
| DELETE `/v1/cards/:id` / POST `.../archive` / `.../restore` | lifecycle |
| GET `/v1/cards/:id/similar?k` → `{cards}` (with `score`) | detail similar |
| GET `/v1/search?q` → `{cards,exact_ids}` | search |
| GET `/v1/public/feed|search|cards/:id` | guest mode (no auth) |

Card wire shape: `id, user_id, type` (`article|image|note|product|book|video|
social|movie|audio`), `title?, content?, url?, image_url?, tags[], metadata{}`
(incl. `domain, favicon, site_name, image_width, image_height`), `dupe_count,
enrichment_status (pending|done|failed), created_at, updated_at, deleted_at?,
archived_at?, score?`. Optionals are *absent*, not null — decoder must tolerate
missing fields. Media is URL-referenced only (no upload endpoint): image capture
= pasting an image URL.

Capture flow: optimistic insert into AppModel → POST → replace with server card
→ poll `GET /v1/cards/:id` every 2s (max 60s) while `pending`, card tile shows
`shimmer` + status chip; on `done` swap in enriched fields, on `failed`/timeout
show quiet retry affordance. Serendipity: client-side — fetch a page, shuffle
locally (no `/random` endpoint). Spaces: named saved filters `{name, type?,
tags[], query?}` persisted to `localStorage("mymind-spaces")`; rendered as chips
above the feed. When the backend later exposes `/v1/spaces`, swap persistence —
model shape already matches the server table (`name, query, is_smart`).

### D5 — Build pipeline
- `build.hxml`: `-cp src -lib coconut.vdom -lib coconut.ui -lib tink_core
  -main ui.Main -js www/app.js -dce full`.
- `www/index.html` (static) + Vite root `www/`, UnoCSS Vite plugin; scripts in
  `package.json` (bun): `dev` = haxe watch (`chokidar "src/**/*.hx" -c "haxe
  build.hxml"`) + `vite` concurrently; `build` = `haxe build.hxml && vite build`;
  `test` = `haxe tests.hxml && node bin/tests.js`; `check` = build + test +
  `oxlint uno.config.ts vite.config.ts`.
- `.oxlintrc.json` per global standard (correctness/suspicious/perf = error) —
  the TS surface is only the two config files.
- Capacitor phase: `bunx cap add ios`, `webDir: "dist"`, appId
  `com.mymind.haxe`; no plugins beyond Preferences (token storage parity);
  `MYMIND_API_URL` points at the deployed API (bearer ⇒ CORS-free natively).
  Learned from the archived Capacitor post-mortem: the shell ships *no* share
  extension and no native bridges — it is a viewer/capture app only, which is
  exactly what the post-mortem said WebView shells are good at.

### D6 — Testing
utest over core: `Decode` against fixture JSON files captured from the live API
(`fixtures/*.json` checked in), `Filters` (type/tag/space combinations),
`AppModel` transitions (auth signin/signout/401-expiry, optimistic capture →
enrichment settle, archive/restore flips lists), Http mock verifying bearer
header + 401 handling. Red/green discipline: write the failing test first per
behavior. No DOM tests; visual verification is a user-driven session.

## Risks / Trade-offs

- [coconut is niche; sparse docs] → versions pinned via local haxelib repo;
  D1 embeds the canonical component pattern; UI surface kept to ~15 views;
  fallback if hxx/macro friction blocks progress: render with plain
  `js.Browser.document` calls behind the same AppModel (core unaffected).
- [UnoCSS extraction from .hx] → shortcuts keep class lists literal; add an
  `uno-safelist` for any dynamically-composed class (e.g. tag colors).
- [No spaces/graph endpoints server-side] → spaces are client-local (D4);
  graph is out of scope — do not build against unshipped routes (the Swift
  repo's "graph draws no edges" bug is the cautionary tale).
- [CORS for web origin] → dev uses a Vite proxy `/v1 → localhost:3000`;
  deployed web origin must be added to `CORS_ORIGINS` (documented in tasks).
- [Enrichment polling load] → poll only cards created this session, capped.
- [JWT in localStorage (web)] → accepted for v1, parity with prior clients;
  Capacitor uses Preferences.

## Open Questions

- Deployed API base URL for production builds (Coolify/Hetzner hostname) — needed
  only at the ship task; local compose works for all development.
