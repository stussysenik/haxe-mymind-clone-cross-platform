# haxe-mymind-client

Haxe mymind client with a headless core and a browser shell behind a strict seam.

**Reviewed 2026-11-27** · 2026-07-18 → 2026-07-18 · 25 commits

- **What it is** — Coconut-view mymind client with a pure Haxe core, Vite bundling, UnoCSS, and a Bun runner
- **Focus** — Prove every UI transition without a DOM by banning `js.html.*` from `src/core/`
- **Learning outcome** — Drive the whole app model from `utest` while views stay thin observers
- **Innovation** — Only auth fields and in-flight search text are view-local; token, route, filter, and theme all live in one `AppModel`
- **Build** — one-day build, 25 commits

## Screenshots / evidence

No captured visual surface — client repo with no committed screenshots

## Run

```bash
./setup.sh
MYMIND_API_URL=http://localhost:3001 bun run dev
bun run build
bun run test
bun run check
```

## Details

Vite proxies `/v1` on port 5173 so development stays same-origin; `MYMIND_API_URL` is baked in at build time, and the API's `CORS_ORIGINS` plus `SHOWCASE_USER_ID` gate browser and guest modes
