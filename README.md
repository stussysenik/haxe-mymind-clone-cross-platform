# haxe-mymind-client

A mymind client written in Haxe. One codebase compiles to one `app.js`; the
browser is the only runtime it currently ships to.

The point of the repo is the seam down the middle: **`src/core/` never imports
`js.html.*`**. Model, API wrapper, decoder, filters, and routing compile and run
headless under `utest`, so every transition the UI can trigger is provable
without a DOM. `src/ui/` is the browser end — coconut views plus the two
implementations (`FetchHttp`, `BrowserStorage`) of the seams `core` declares.

## Stack

| Piece | Choice | Version |
|---|---|---|
| Language | Haxe | 4.3.7 |
| UI | `coconut.ui` / `coconut.vdom` / `coconut.data` | 0.12.0 / 0.10.1 / 0.12.1 |
| State & async | `tink_core`, `tink_state`, `tink_pure` | 2.1.1 / 1.0.0-beta.3 / 0.7.0 |
| Tests | `utest` | 1.13.2 |
| Styling | UnoCSS (all tokens in `uno.config.ts`) | ^66 |
| Bundler | Vite | ^6 |
| Runner | Bun | 1.3.14 |

Views carry only utility and shortcut class names, written literally so UnoCSS
can extract them — a computed class name is a class name that will not exist in
the generated stylesheet.

## Run it

```bash
./setup.sh                                   # haxelib deps + bun install
MYMIND_API_URL=http://localhost:3001 bun run dev
```

`bun run dev` serves on :5173 and proxies `/v1` to the API, so development is
same-origin and never touches CORS. The proxy is the reason `__MYMIND_API_URL__`
is defined as `''` during `serve` and as the real base only for `build`.

| Command | What it does |
|---|---|
| `bun run dev` | Haxe watch + UnoCSS watch + Vite |
| `bun run build` | Production bundle into `dist/` |
| `bun run test` | Headless `utest` over `src/core/` |
| `bun run check` | build + test + lint — the gate before any commit |

## The API

The backend is `~/Desktop/mymind-api` (Elysia on Bun + SurrealDB); its OpenAPI
contract is served at `GET /openapi/json`. `src/core/Api.hx` is a typed wrapper
over the endpoints this client uses, and `src/core/Decode.hx` is the only place
that touches wire JSON.

Two backend env vars decide what this client can do. **Neither needs an API code
change** — both are already read from the environment.

### `CORS_ORIGINS` — required for the browser build

A production bundle calls the API cross-origin, so the client's own origin must
be on the allowlist. Unset, `@elysiajs/cors` is configured with `origin: false`
and no `Access-Control-Allow-Origin` header is emitted at all — the request
still reaches the server and still gets a normal status, but the browser
discards the response, which reads in the client as a bare network error rather
than anything the API said.

Verified against a local instance:

```
CORS_ORIGINS=http://localhost:4173

  Origin: http://localhost:4173  → 401, Access-Control-Allow-Origin: http://localhost:4173
  Origin: http://evil.test       → 401, (no ACAO header — browser blocks)
```

Set it to the deployed client's origin, comma-separated for more than one.

### `SHOWCASE_USER_ID` — required for guest mode

Every `/v1/public/*` route **404s** unless this names the user whose cards are
the showcase corpus. That is deliberate on the API side — an unconfigured
showcase has no public surface rather than a default one. Guests in this client
read the feed, search, and open cards through those three routes only; with the
var unset, "Look around first" leads to an error state, not an empty one.

Guest mode is read-only by construction: filters, spaces, capture, and the
lifecycle actions are hidden, `Cmd/Ctrl+A` is gated, and the similar-minds rail
is skipped entirely because `/v1/cards/:id/similar` has no public twin and could
only answer 401.

## Deploying

The client is a static bundle — `bun run build` and serve `dist/`. The API base
URL is **baked in at build time**, so it is a build input, not a runtime one:

```bash
MYMIND_API_URL=https://<api-domain> bun run build
```

On the API side, set `CORS_ORIGINS` to wherever `dist/` is served from (and
`SHOWCASE_USER_ID` if guest mode should exist), then redeploy. `mymind-api`
deploys through Coolify — `bun run deploy` in that repo triggers the webhook and
polls `/health` until the new revision answers. See its `OPERATIONS.md`.

## Layout

```
src/core/    headless — no js.html.*, fully unit-tested
  Model.hx     Card, Space, AuthState, ApiError
  Api.hx       typed wrapper over the endpoints used here
  Decode.hx    wire JSON → Model, the only parsing in the app
  AppModel.hx  the single source of truth; every view observes this
  Filters.hx   ranking, filtering, reshuffling — pure functions
  Routes.hx    hash ↔ Route, round-trip tested
  Http.hx / Storage.hx   the two seams ui/ implements
src/ui/      the browser end — views + FetchHttp/BrowserStorage
tests/       utest suites over src/core/
```

`AppModel` holds all durable state. The only view-local state in the app is the
auth form's fields and the search box's in-flight text — everything else
(token, route, filter, theme) lives in the model, which is why the test suite
can drive the whole app without rendering anything.
