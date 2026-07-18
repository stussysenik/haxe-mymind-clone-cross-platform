# Handoff — after task groups 1 and 2

Session of 2026-07-18. Groups **1 (scaffold)** and **2 (core domain)** are done,
committed, and green. Next session starts at **task 3.1**.

## Where things stand

`bun run check` is green end to end: Haxe build → Vite build → 27 utest cases /
104 assertions under Node → oxlint clean.

```
src/core/     Model, Decode, Http (seam), Api, Filters, Storage, AppModel
src/ui/       Main.hx — placeholder masonry only, this is what group 3 replaces
tests/        TestDecode, TestApi, TestFilters
fixtures/     captured from the live API, embedded via -resource
```

## Decisions taken during the build (design.md deltas)

1. **UnoCSS runs through `@unocss/cli`, not the Vite plugin.** The plugin's
   `content.filesystem` globs resolve against Vite's `www/` root, so scanning
   `src/**/*.hx` silently produced an empty stylesheet. `bun run css` writes
   `www/uno.gen.css`, which `www/main.js` imports. Extraction from hxx is
   verified — `.masonry` and `.card-title` appear in the built CSS.

2. **Every model collection is `tink.pure.List`, not `Array`.** coconut.data
   refuses to observe a mutable type, and `Array.length` is mutable. This
   reaches `Card.tags`, `Filter.tags`, `SearchResult`, `CardPage` and
   `Space.tags`. Use `.toArray()` at the edges where indexing is needed.

3. **`ApiError` constructors must be written qualified.**
   `tink.core.Error.ErrorCode` defines its own `Unauthorized` (= 401) and
   silently shadows the enum, which made 401 responses decode as an `Int`.
   A test caught it; keep writing `ApiError.Unauthorized`.

## Two things the live API told us that design.md did not

- **Feed responses carry a 384-float `embedding` on every card** (~8KB/card;
  a 40-card page is ~320KB of payload the client throws away). The decoder
  ignores it. Worth raising as a backend change later — out of scope here.
- `GET /v1/cards/:id/similar` returns `{"cards":[]}` on a small corpus, so the
  similar-minds section (task 4.4) needs its empty state exercised from the
  start.

## Running it

The local API is already up on **:3001** (not 3000 — a Next.js app squats
there). `MYMIND_API_URL=http://localhost:3001 bun run dev`.

Fixture account: `haxe-fixtures@local.test` / `fixture-pass-123`, holding three
cards (note / article / image).

## Next: task 3.1

Group 3 is pure UI over an AppModel that is already tested. Follow the
component pattern in design.md D1, keep class names literal so UnoCSS can
extract them, and add every new `.hx` view under the existing `css` script glob.
