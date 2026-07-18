# Proposal: build-haxe-mymind-client

## Why

Seven prior frontends (Next.js, Nuxt, Laravel, Redwood, Reflex, FastHTML, Swift)
each rebuilt the same product and each stalled on the same things: data-layer
drift (solved since by the shared `mymind-api`), knowledge-graph churn, media
fidelity regressions, and enrichment-progress UX. None shipped as *the* finished
client. This change builds the final one — a single Haxe codebase compiled to one
JS artifact that ships to web (Vite), with mobile shells as follow-on changes.

**Thesis (what this project exists to prove):** Haxe is production-ready for
DOM products — the daily-tasks/business-CRUD class of app that React owns —
1:1 on features and feel, with typed end-to-end models, macro-derived
reactivity, and one compiled artifact that coexists cleanly with native hosts
(Swift) and the web. The deliverable is evidence, not advocacy: a finished
product plus measured claims. Scope is locked to what the backend actually
serves today; nothing the previous attempts re-litigated gets rebuilt
speculatively.

## What Changes

- New Haxe application in this repo: `src/core/` (DOM-free typed models, API
  client, filter/search/auth state machines) + `src/ui/` (coconut.ui views).
- Design system as a single `uno.config.ts`: theme tokens (colors/type/radii/
  shadows from the proven `mymind-clone-web` palette) + tachyons-style semantic
  shortcuts. No component CSS files.
- Full core product loop against `mymind-api` `/v1`: auth (signup/signin, 30d JWT),
  masonry mind feed, capture (link/note/image-URL) with optimistic save +
  enrichment polling, card detail/edit, tags, text+semantic search, similar
  cards, serendipity (client-side random), archive/trash lifecycle, guest mode
  via `/v1/public`.
- Client-side **spaces** (saved filters persisted locally) — backend `space`
  table has no HTTP routes yet, so spaces are a pure client capability for now.
- Vite + UnoCSS web build producing one static `dist/`; the `Storage`/`Platform`
  seams keep that artifact embeddable by future native shells.
- utest suite over `core/` (decoding fixtures, reducers, filters) run headless.

Out of scope (deliberately, per rebuild-history evidence): knowledge graph UI,
weave, browser extensions, offline sync/IndexedDB queue, import/export, WebGPU
effects, in-browser AI, share extension (post-mortem showed it needs native).

## Capabilities

### New Capabilities
- `core-domain`: typed card/user/space models, API decoding, filter and search
  logic, auth + sync state machines — DOM-free, cross-target, unit-tested.
- `api-client`: HTTP client for `mymind-api` `/v1` (bearer auth, all card CRUD +
  search/similar/public endpoints), matching the served OpenAPI contract.
- `design-system`: UnoCSS theme + shortcuts as the single styling source; light/
  dark themes; masonry, card, chip, modal primitives as shortcuts.
- `mind-feed`: masonry Everything view with type/tag filters, pagination,
  loading/empty states, card components per type.
- `capture`: add-modal (URL vs note auto-detect), optimistic create, enrichment
  status polling until `done`/`failed`.
- `card-detail`: detail overlay with edit (title/content/tags), similar cards,
  archive/delete/restore actions.
- `search-and-spaces`: search bar hitting `/v1/search` (exact + semantic ranked),
  serendipity view, client-side spaces (named saved filters).
- `auth-shell`: signup/signin/guest routes, token storage, app routing shell,
  settings (theme toggle).
- `platform-shells`: Vite web build around the one compiled bundle, with the
  storage/platform seams a native shell needs already in place. (Capacitor was
  originally scoped here; dropped — see Follow-on changes.)

### Modified Capabilities
<!-- none — greenfield repo, no existing specs -->

## Impact

- New code: this repo only (greenfield). Backend `mymind-api` is consumed as-is.
- Dependencies: haxelibs coconut.ui/coconut.data/coconut.vdom/tink_core/utest;
  npm vite/unocss (+ @capacitor/* in the mobile phase).
- Operational: the web origin must be added to `CORS_ORIGINS` on the deployed
  `mymind-api`; native/Capacitor bearer clients are unaffected.
- Risk: coconut is a niche library — mitigated by pinning versions and a
  known-good component pattern embedded in design.md.

## Deliverables & Outcomes

Implementation outcomes (this change):
1. **The product** — complete mymind client (auth, feed, capture + enrichment,
   detail/edit, search, spaces, serendipity, archive/trash, guest mode, dark
   mode) against the untouched shared `mymind-api`. Done at archive time.
2. **The artifact** — one compiled `app.js` + static `dist/`, deployable to any
   static host; deploy runbook documented (blocked only on provisioning).
3. **The proof harness** — headless utest suite over `core/` and the
   `bun run check` gate (build + tests + oxlint), green on every commit.

Research outcomes (follow-on changes, in order):
4. `feed-120fps-pass` — frame-budget work on the DOM: CSS containment +
   `content-visibility` on the feed, compositor-only transitions, image
   attribute hygiene. Outcome: a DevTools trace showing sustained frame budget,
   and documented notes on where the DOM ceiling actually is.
5. `swift-host-shell` — a hand-written minimal SwiftUI host (WKWebView +
   script-message bridge, native storage) embedding the identical `dist/`.
   Outcome: proof the artifact is tamed by a first-class native host with ~tens
   of lines of Swift, no third-party shell toolchain. (Replaces the original
   Capacitor task — Capacitor hides exactly the interop this project exists to
   showcase, and its share-extension seam killed a prior attempt.)
6. `haxe-vs-react-writeup` — public benchmark/essay with measured claims:
   bundle size vs. an equivalent React build, frame traces, LOC, type-safety
   story. This is the thesis deliverable; the app is its evidence.

## Follow-on changes

`feed-120fps-pass`, `swift-host-shell`, `haxe-vs-react-writeup` — each a
separate openspec change, independently verifiable, opened after this change
archives. Explicitly rejected: Capacitor shell (off-thesis, third-party
toolchain), Haxe backend (mymind-api is shared and must stay untouched), and
canvas/GPU rendering engine (a different product; revisit only if the 120fps
pass measures a real DOM ceiling).
