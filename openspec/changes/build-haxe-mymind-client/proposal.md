# Proposal: build-haxe-mymind-client

## Why

Seven prior frontends (Next.js, Nuxt, Laravel, Redwood, Reflex, FastHTML, Swift)
each rebuilt the same product and each stalled on the same things: data-layer
drift (solved since by the shared `mymind-api`), knowledge-graph churn, media
fidelity regressions, and enrichment-progress UX. None shipped as *the* finished
client. This change builds the final one — a single Haxe codebase compiled to one
JS artifact that ships to web (Vite) and mobile (Capacitor shell) — and in doing
so demonstrates that Haxe (typed end-to-end, macro-derived reactive models,
multi-target) is an underrated stack for SaaS design engineering. Scope is locked
to what the backend actually serves today; nothing the previous attempts
re-litigated gets rebuilt speculatively.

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
- Vite + UnoCSS web build; Capacitor iOS shell wrapping the same `dist/`.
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
- `platform-shells`: Vite web build and Capacitor iOS shell around the one
  compiled bundle.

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
