# Make the feed hold 120fps — and find out where the DOM stops

## Why

The client is finished and its behavior is specified (34 requirements, archived
`2026-07-18-build-haxe-mymind-client`). Nothing in that baseline says anything
about *speed*. That gap matters more here than in a normal product, because the
thesis this repo exists to prove — Haxe is 1:1 with React for production DOM
products — is settled on the axis nobody concedes: rendering performance.

A masonry feed is the honest place to test it. It is the one screen that grows
without bound, mixes images with text, reflows on every filter toggle, and is
what users actually stare at. If Haxe + coconut.vdom can hold a 120Hz frame
budget here, the claim is evidence. If it cannot, the interesting result is
*why* — and whether the ceiling belongs to coconut, to the DOM, or to the
layout mode we chose.

So this change is measurement-led on purpose. Optimizing first would produce a
faster feed and a worthless writeup: no baseline means no before/after, and
"we applied the usual CSS containment advice" is not evidence of anything.
Numbers first, then fixes aimed only at what the numbers indict.

## What Changes

**Phase 1 — instrument and baseline (no optimization).**
Build a repeatable perf harness that renders the feed at realistic and punishing
card counts from generated fixtures, drives the four interactions that plausibly
drop frames, and records frame timings. Establish a committed baseline.

**Phase 2 — fix what the baseline indicts.**
Each optimization must cite the measurement that justifies it. An idea with no
supporting number does not land, however conventional it is.

**Phase 3 — write down where the ceiling is.**
Document what was reached, what resisted, and which layer owned each limit.
This is the raw material `haxe-vs-react-writeup` consumes.

### Named hypotheses

Measurement is only credible if it can come back negative, so the suspects are
named up front and each is falsifiable:

- **H1 — `columns` masonry reflows globally.** The feed is CSS multi-column
  (`uno.config.ts:35`, `.masonry { columns: 1..4 }`). Multi-column balances
  content across all columns, so appending page N+1 may cost O(total) layout
  rather than O(appended). Predicts: load-more frame cost grows with cards
  already on screen. Falsified if append cost stays flat.
- **H2 — unkeyed list diffing.** `FeedView.hx` iterates `<for {card in
  model.cards}>` with no key on `CardTile`. If coconut.vdom cannot pair old and
  new children by identity, a filter toggle may re-patch every tile instead of
  the changed ones. Predicts: filter cost scales with list length even when few
  tiles actually change. Falsified if coconut already keys positionally at
  equivalent cost.
- **H3 — offscreen tiles are not free.** No `content-visibility` or `contain`
  anywhere. Predicts: scroll and reflow costs track total DOM nodes rather than
  visible ones.
- **H4 — image decode blocks the main thread.** Tiles use `loading="lazy"`
  without `decoding="async"`. Predicts: long frames correlate with images
  entering the viewport.
  **Deferred — not measured in this change.** The generated fixtures point at
  synthetic image URLs that do not resolve, so no decode occurs and the harness
  would report H4 refuted for a reason that has nothing to do with the feed.
  H4 therefore carries the verdict *not measured*, never *refuted*, until the
  harness serves real pixels. Tile geometry is unaffected: `CardTile` reserves
  the image box from `image_width/height` via `aspect-ratio`, so H1–H3 measure
  faithful layout regardless.

H1 and H3 pull against each other in one specific way worth stating: the
standard fix for H3 (`content-visibility: auto`) skips layout for offscreen
content, but multi-column needs to lay out everything to balance columns. If
both are real, the resolution is likely abandoning `columns` for a masonry mode
that permits virtualization — a design change, not a CSS tweak, and one that
must be justified by numbers before it touches the design system.

### Explicitly out of scope

- **Canvas/WebGL rendering.** Rejected in `build-haxe-mymind-client` as a
  different product. If Phase 1 measures a genuine DOM ceiling, that is a
  finding to write up, not a license to rewrite the renderer here.
- **Backend/API latency.** The harness serves fixtures, so network time is held
  out of the frame budget deliberately. Feed responsiveness under a slow API is
  a separate concern.
- **Optimizing any screen but the feed.** Detail, capture, and serendipity stay
  untouched unless the feed work changes shared primitives.

## Impact

- Affected specs: `mind-feed` (gains a frame-budget requirement), `perf-harness`
  (new capability — the measurement tooling and its baseline).
- Affected code: `src/ui/FeedView.hx`, `src/ui/CardTile.hx`, `uno.config.ts`
  (only if measurement indicts the layout mode), plus new harness files.
- Affected process: this is the first change permitted to use browser
  instrumentation as a primary signal. Unit tests remain the gate for `core/`
  logic; traces are the gate for frame timing, because no unit test can observe
  a dropped frame. `bun run check` must stay green throughout.
