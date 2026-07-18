# Tasks: build-haxe-mymind-client

Each task ends green on `bun run check` (once it exists, task 1.4) and is one
atomic commit. Verify against the local API (`cd ~/Desktop/mymind-api && bun run
dev`) — capture fixtures from it, never hand-write them.

## 1. Scaffold & design system

- [x] 1.1 Init toolchain: `haxelib newrepo`; install coconut.ui, coconut.data, coconut.vdom, tink_core (record versions in README); `bun init` with vite + unocss + chokidar-cli; `.oxlintrc.json` per global standard
- [x] 1.2 Write `uno.config.ts` — full theme tokens + shortcuts from design.md D2 — plus `www/index.html`, minimal global CSS (fonts, resets), `vite.config.ts` with UnoCSS plugin, `/v1` dev proxy, and `MYMIND_API_URL` define
- [x] 1.3 `build.hxml` + `src/ui/Main.hx` rendering a static masonry of placeholder cards using only shortcut classes (proves hxx → UnoCSS extraction end-to-end)
- [x] 1.4 `tests.hxml` + utest bootstrap + `package.json` scripts `dev`/`build`/`test`/`check`; commit scaffold

## 2. Core domain (test-first)

- [x] 2.1 Capture wire fixtures from the live local API into `fixtures/` (signin response; cards list incl. pending/done/absent-optional variants; search response)
- [x] 2.2 `core/Model.hx` + `core/Decode.hx` with red/green tests over fixtures (minimal note, unknown type fallback, absent optionals)
- [x] 2.3 `core/Http.hx` abstraction + `core/Api.hx` covering every design.md D4 endpoint; tests with mocked Http assert paths, bearer header, `Outcome` errors, 401 → SessionExpired
- [x] 2.4 `core/Filters.hx` (type/tag/space AND-filtering, shuffle-without-repeat for serendipity) with tests
- [x] 2.5 `core/AppModel.hx` transitions — auth signin/signout/expiry, load pages, optimistic capture insert/replace/rollback, enrichment poll settle, archive/delete/restore collection moves — all tested headless

## 3. Feed & shell UI

- [x] 3.1 Hash router + app shell: header nav (Everything/Serendipity/Archive/Trash/Settings), auth gate, guest entry
- [x] 3.2 Signin/signup views wired to AppModel; token persistence; session-expired notice (note: 2.5's headless coverage only landed here, and only for the auth slice — capture/poll/lifecycle transitions are still untested; cover them in 4.1/4.2/4.3)
- [ ] 3.3 Card tiles per type (image-led, typographic note, link with favicon+domain) + masonry feed with shimmer skeleton, empty-hero, load-more
- [ ] 3.4 Filter bar: type chips, tag taps, clear affordances (server refetch via `?type`/`?tag`)

## 4. Capture & detail

- [ ] 4.1 Add modal: URL/image/note auto-detect, Cmd/Ctrl+A open, Cmd/Ctrl+Enter save, optimistic insert + rollback toast
- [ ] 4.2 Enrichment polling loop (2s, 60s cap, session-created cards only) with in-place tile settle + pending chip
- [ ] 4.3 Detail overlay route: media/content, inline title/content/tag editing via PATCH (optimistic), lifecycle actions
- [ ] 4.4 Similar-minds section in detail (hide when empty/unenriched); overlay-to-overlay navigation

## 5. Search, spaces, serendipity, settings

- [ ] 5.1 Search bar → `/v1/search` (300ms debounce), exact-first ordering, no-results state, Esc clear
- [ ] 5.2 Spaces: create-from-current-filter, localStorage persistence (server-shaped model), spaces row, delete
- [ ] 5.3 Serendipity view: focus card, arrow/swipe nav, reshuffle
- [ ] 5.4 Settings view: theme toggle (persisted, no-FOUC inline script), sign-out, version/API display; archive + trash routes with restore

## 6. Ship

- [ ] 6.1 Guest mode over `/v1/public/*` (read-only feed/search/detail, banner + signin CTA)
- [ ] 6.2 Production web build verified against deployed API; document required `CORS_ORIGINS` addition; deploy `dist/` to static host
- [ ] 6.3 Capacitor iOS shell: `bunx cap add ios`, Preferences token storage, build with production `MYMIND_API_URL`; hand device run to user's testing session
- [ ] 6.4 README (stack, run/dev/test, pinned versions, API contract pointer) + final `bun run check` green + archive this change
