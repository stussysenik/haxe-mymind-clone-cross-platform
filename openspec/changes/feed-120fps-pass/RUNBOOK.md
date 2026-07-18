# Trace run procedure (task 1.3)

The four interactions are scripted in `www/perf-drive.js`. This file records how
to run them and what the numbers do and do not mean. Task 1.4 records a baseline
by following it; it should not need to re-derive any of this.

## Run

```
bun run perf                 # haxe + css + vite with HMR disabled
```

Then open `http://localhost:5173/perf.html?n=<corpus>&seed=1` and call, in order:

```js
await drive.render()              // load-cost marks + display calibration
await drive.loadMoreSeries(5)     // H1: does append cost grow with list size?
await drive.filter('design')      // H2: does one tag toggle re-patch everything?
await drive.scroll(120)           // H3: does scroll cost track total or visible?
```

`drive.render()` must run first — it calibrates the display refresh that every
later verdict is measured against.

Wrap each call in a DevTools trace (`performance_start_trace` with
`reload: false, autoStop: false` → call → `performance_stop_trace`) for the
script/layout/paint attribution task 1.4 needs. The two instruments answer
different questions: the driver says *how many frames were late*, the trace says
*which layer spent the time*.

Initial render is a page-load cost, so it is traced with `reload: true` instead
and `drive.render()` reports what the load left behind.

## HMR is disabled structurally, and `--no-hmr` does not exist

Vite 6 has no `--no-hmr` CLI flag — passing it exits with `Unknown option`. HMR
is instead disabled via `server.hmr` in `vite.config.ts`, gated on `MYMIND_PERF=1`
which `bun run perf` sets, so ordinary `bun run dev` keeps hot reload.

This matters because an HMR remount mid-run re-runs the harness entry, appending
a second page of fixtures and silently doubling the card count under
measurement — a contaminated baseline that still looks plausible.

## Two instrument corrections already made — do not undo them

Both were found by running the driver and disbelieving its first output.

1. **The 120fps budget is unmeasurable on a 60Hz panel.** The first run reported
   "60 of 60 frames over budget", which was vsync, not stutter. Frames are now
   judged against the *observed* refresh, `late` counts genuine dropped frames,
   and `holds120` reports `null` rather than a pass or fail when the display
   cannot produce 120 frames a second. **A baseline recorded on a 60Hz display
   cannot answer this change's headline question** — record the refresh rate
   with every number, and get a 120Hz display before claiming a 120fps verdict.

2. **The idle tail was drowning the interaction.** `during` and `tail` are
   summarized separately and must never be merged: the tail is 20 idle frames
   against roughly 3 frames of real work, so blending them collapsed every
   percentile onto the refresh interval. `wall` stops at settle for the same
   reason — it read 372ms when the work took 50ms and the rest was the pad.

The detector was proven to go red by blocking the main thread for 50ms mid-scroll
(`late: 1`, `worstIntervals: 3.05`) and green with the block removed. A frame
detector that only ever reports zero is not evidence of anything.

## Known measurement floor — read before recording a baseline

`settle()` waits 3 stable frames, so no interaction can measure faster than
~3 frames (~50ms at 60Hz). At `n=400` every interaction sits *at* that floor:

```
cards after: 80, 120, 160, 200   →   wall: 40.5, 50.0, 50.3, 50.2ms, late 0
```

Flat append cost looks like H1 falsified, and it must not be recorded as such.
At these counts the feed is faster than the instrument can resolve, so this
series shows only that nothing is slow enough to see yet. Task 1.4 has to push
card counts high enough to clear the floor before any hypothesis gets a verdict;
if the feed never clears it, the honest finding is that the ceiling is above the
range tested, not that the hypotheses were refuted.
