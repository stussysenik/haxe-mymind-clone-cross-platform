# Tasks

## 1. Instrument (no optimization lands in this phase)

- [x] 1.1 Add a seeded fixture generator producing N cards in real API shape;
      prove it by decoding its output through `core.Decode` in a unit test.
      Lives in `core/` so it stays DOM-free and testable headless.
- [x] 1.2 Add a harness page that mounts `FeedView` against generated fixtures
      at a card count given by query param, bypassing the network.
- [x] 1.3 Script the four interactions (initial render, load-more, filter
      toggle, sustained scroll) as a repeatable trace run. Serve the harness
      with HMR disabled — an HMR remount mid-run appends a phantom page and
      silently doubles the card count under measurement. Driver in
      `www/perf-drive.js`, procedure in `RUNBOOK.md`. Vite has no `--no-hmr`
      flag; HMR is disabled via `server.hmr` gated on `MYMIND_PERF=1`.
- [ ] 1.4 Record the baseline across several card counts with script/layout/
      paint attribution; commit it with its environment (browser, refresh rate,
      throttle). Two constraints from 1.3 bind this task: the measurement floor
      is ~3 frames, and `n=400` sits entirely on it, so card counts must go high
      enough to clear it before any hypothesis gets a verdict; and a 60Hz
      display cannot answer the 120fps question at all — record the refresh with
      every number and treat `holds120: null` as unmeasured, never as passed.
- [ ] 1.5 Write each hypothesis verdict (H1–H3) against the numbers, including
      the refuted ones. H4 records *not measured* — the fixtures carry no
      decodable pixels, so a refutation would be an artifact. **Gate: no code
      in `src/ui/` changes before this task is done.**

## 2. Fix what the baseline indicts

Ordered by expected cost, but the baseline reorders this — only indicted items
run, and each cites its measurement.

- [ ] 2.1 If H2 confirmed: key the card list so diffing pairs tiles by identity.
- [ ] 2.2 If H3 confirmed: apply containment so offscreen tiles skip layout and
      paint. Note the H1/H3 interaction — this may be incompatible with
      `columns` masonry, which forces 2.3.
- [ ] 2.3 If H1 confirmed and 2.2 is blocked by it: replace the multi-column
      layout with a masonry mode that permits skipping offscreen work. Design
      system change — token/shortcut edits stay in `uno.config.ts`, and the
      visual result must be indistinguishable from the current feed.
- [ ] 2.4 H4 is unmeasured, so nothing here is indicted and no image change
      lands. Adding `decoding="async"` on a hunch is exactly the unjustified
      optimization this change exists to refuse. Carry it forward instead.
- [ ] 2.5 Rerun the harness after each landed fix; record the delta. A fix that
      does not move its target number gets reverted, not kept.

## 3. Write down the ceiling

- [ ] 3.1 Record final numbers against baseline, per interaction and card count.
- [ ] 3.2 Document where the budget held and where it did not, attributing each
      limit to coconut, the DOM, or the layout mode.
- [ ] 3.3 Note what this implies for the Haxe-vs-React comparison, including any
      result that weakens the thesis — `haxe-vs-react-writeup` needs an honest
      input, not a favorable one.

## 4. Validate

- [ ] 4.1 `bun run check` green (build + headless core tests + oxlint).
- [ ] 4.2 Feed behavior unchanged: the archived `mind-feed` requirements still
      hold — same masonry reading order, same skeleton, same enrichment
      settling, same empty states.
- [ ] 4.3 `openspec validate feed-120fps-pass --strict`.
