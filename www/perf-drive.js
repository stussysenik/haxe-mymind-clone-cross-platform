// Drives the four interactions under measurement, one call each, so a trace run
// is a fixed script rather than a hand-typed sequence that drifts between runs.
//
// Two instruments run at once and answer different questions:
//   - this file, via rAF timestamps -> *how many frames were late* (the budget);
//   - the DevTools trace wrapped around the call -> *which layer was to blame*
//     (script / layout / paint attribution, needed by task 1.4).
// Neither replaces the other. The frame numbers here are the verdict; the trace
// is the explanation.
//
// Honest limit of the rAF instrument: it observes frames the browser *chose to
// deliver*, so it cannot distinguish "frame dropped" from "no frame needed".
// That is why every interaction records over a window that starts before the
// mutation and runs until the DOM settles plus a fixed idle tail — during that
// window the compositor has continuous work, so a gap is a real dropped frame.
// Outside such a window the counts would be meaningless; do not read them there.

/* eslint-disable no-await-in-loop -- Every loop here steps the browser one frame
   at a time on purpose. Awaiting these in parallel would collapse the frames
   being measured into one, which is precisely the thing under measurement.
   Scoped to this file: the rule stays on for app code. */

const TAIL_FRAMES = 20 // idle frames recorded after settle, to catch late layout

/**
  Observed display refresh interval, in ms, measured once at startup.

  This exists because the first run of this harness reported "60 of 60 frames
  over the 120fps budget" on a 60Hz display — a catastrophic-looking number that
  was only vsync. A frame budget cannot be judged against a rate the display
  never offered, so every result carries the refresh it was measured at, and the
  120fps verdict is reported as unmeasurable rather than failed when the panel
  cannot produce 120 frames in a second.
**/
let refreshMs = 1000 / 60

async function calibrate(samples = 40) {
  const gaps = []
  let last = performance.now()
  for (let i = 0; i < samples; i++) {
    const t = await raf()
    gaps.push(t - last)
    last = t
  }
  gaps.sort((a, b) => a - b)
  refreshMs = gaps[Math.floor(gaps.length / 2)]
  return { refreshMs: round(refreshMs), refreshHz: Math.round(1000 / refreshMs) }
}

/** Records inter-frame gaps until stopped. */
function recorder() {
  const gaps = []
  let last = performance.now()
  let live = true
  const tick = (now) => {
    if (!live) return
    gaps.push(now - last)
    last = now
    requestAnimationFrame(tick)
  }
  requestAnimationFrame(tick)
  return {
    mark: () => gaps.length, // split point between the mutation and its idle tail
    stop: () => {
      live = false
      return gaps
    },
  }
}

function summarize(gaps) {
  const sorted = [...gaps].sort((a, b) => a - b)
  const at = (q) => (sorted.length ? sorted[Math.min(sorted.length - 1, Math.floor(sorted.length * q))] : 0)
  return {
    frames: gaps.length,
    // A dropped frame is one the display had room for and did not get, so the
    // threshold is the *observed* refresh, not an aspirational one. 1.5x catches
    // a missed vsync without flagging jitter within a single interval.
    late: gaps.filter((g) => g > refreshMs * 1.5).length,
    // How many refresh intervals the worst frame consumed. Display-independent,
    // so this number stays comparable across machines — unlike raw milliseconds.
    worstIntervals: round((sorted[sorted.length - 1] ?? 0) / refreshMs),
    longest: round(sorted[sorted.length - 1] ?? 0),
    p50: round(at(0.5)),
    p95: round(at(0.95)),
    // Null, not false: on a 60Hz panel this change's headline question cannot be
    // answered by this instrument, and recording it as a pass or a fail would be
    // an artifact of the hardware.
    holds120: refreshMs < 1000 / 90 ? gaps.every((g) => g <= (1000 / 120) * 1.5) : null,
  }
}

const round = (n) => Math.round(n * 100) / 100

const raf = () => new Promise(requestAnimationFrame)

/** Resolves once the model reports settled and the count stops moving. */
async function settle() {
  let stable = 0
  let seen = window.perf.cardCount()
  while (stable < 3) {
    await raf()
    const now = window.perf.cardCount()
    stable = window.perf.settled() && now === seen ? stable + 1 : 0
    seen = now
  }
}

async function idleTail() {
  for (let i = 0; i < TAIL_FRAMES; i++) await raf()
}

/**
  Wraps a mutation in the recording window described at the top of the file.

  `during` and `tail` are reported separately and never merged. The first run of
  this harness blended them, and since the tail is 20 idle frames against roughly
  3 frames of real work, every percentile collapsed to the refresh interval and
  the interaction's actual cost was invisible. `wall` likewise stops at settle,
  because a wall time that includes a fixed idle pad measures the pad.
**/
async function measure(mutate) {
  const before = window.perf.cardCount()
  const rec = recorder()
  const t0 = performance.now()
  await mutate()
  await settle()
  const wall = performance.now() - t0
  const split = rec.mark()
  await idleTail()
  const gaps = rec.stop()
  return {
    during: summarize(gaps.slice(0, split)),
    tail: summarize(gaps.slice(split)),
    wall: round(wall),
    cardsBefore: before,
    cardsAfter: window.perf.cardCount(),
  }
}

const drive = {
  /**
    Initial render is a page-load cost, so it cannot be triggered from a page
    that has already rendered. The driver reports what load left behind and the
    caller reloads under trace; the reload *is* the interaction.
  **/
  async render() {
    await settle()
    const display = await calibrate()
    const paint = performance.getEntriesByType('paint').find((e) => e.name === 'first-contentful-paint')
    const nav = performance.getEntriesByType('navigation')[0]
    return {
      ...display,
      fcp: round(paint ? paint.startTime : 0),
      domInteractive: round(nav ? nav.domInteractive : 0),
      loadEnd: round(nav ? nav.loadEventEnd : 0),
      cards: window.perf.cardCount(),
      corpus: window.perf.corpus,
    }
  },

  /** H1: does appending page N+1 cost more as the list already on screen grows? */
  loadMore() {
    return measure(() => window.perf.loadMore())
  },

  /**
    H2: does toggling one tag re-patch every tile? Toggled twice — on, then off —
    so the run leaves the feed as it found it and a repeat run is comparable.
  **/
  async filter(tag) {
    const on = await measure(() => window.perf.toggleTag(tag))
    const off = await measure(() => window.perf.toggleTag(tag))
    return { on, off }
  },

  /**
    H3: does scroll cost track total DOM nodes or visible ones? Scrolls a fixed
    distance per frame rather than jumping, because a jump measures one reflow
    and the question is about sustained cost.
  **/
  async scroll(frames = 120) {
    const step = Math.max(1, Math.round(window.innerHeight / 8))
    window.scrollTo(0, 0)
    await raf()
    const rec = recorder()
    for (let i = 0; i < frames; i++) {
      window.scrollBy(0, step)
      await raf()
    }
    const out = { ...summarize(rec.stop()), scrolled: window.scrollY, height: document.body.scrollHeight }
    window.scrollTo(0, 0)
    return out
  },

  /** Load-more repeated, so H1's growth-with-size prediction is visible in one series. */
  async loadMoreSeries(pages = 5) {
    const out = []
    for (let i = 0; i < pages; i++) {
      if (window.perf.cardCount() >= window.perf.corpus) break
      out.push(await drive.loadMore())
    }
    return out
  },
}

window.drive = drive
