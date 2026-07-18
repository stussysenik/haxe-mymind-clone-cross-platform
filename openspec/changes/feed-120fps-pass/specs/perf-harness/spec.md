# perf-harness Specification

## ADDED Requirements

### Requirement: Deterministic feed fixtures at scale
The harness SHALL generate card fixtures at arbitrary counts from a fixed seed,
so the same run produces the same cards, the same image dimensions, and the same
tag distribution on every machine. Generated cards SHALL match the shape the
real API returns (validated against `fixtures/cards-list.json`), including the
mix of image, note, and link cards that governs tile layout cost.

#### Scenario: Same seed, same feed
- **WHEN** the generator runs twice with the same seed and count
- **THEN** it emits byte-identical fixture output, so two measurement runs differ only by rendering, never by data

#### Scenario: Shape matches the real API
- **WHEN** a generated fixture is fed to the existing `core.Decode` path
- **THEN** it decodes without error and produces the same card variants the real API produces

### Requirement: Interaction-driven frame measurement
The harness SHALL drive the four feed interactions that plausibly drop frames —
initial render, load-more append, filter toggle, and sustained scroll — and
record per-frame timings for each, attributing time to script, layout, and
paint. Measurements SHALL be taken at several card counts so cost curves are
visible, not just single data points.

#### Scenario: Cost is reported as a curve
- **WHEN** load-more is measured at increasing card counts
- **THEN** the report shows cost per card count, making an O(total) curve distinguishable from an O(appended) flat line

#### Scenario: Attribution, not just totals
- **WHEN** a long frame is recorded
- **THEN** the report attributes it across script, layout, and paint, so a coconut cost is distinguishable from a browser layout cost

### Requirement: Committed baseline
The harness SHALL write its results to a committed baseline file recording the
measurement environment (browser version, display refresh rate, CPU throttle
setting). A baseline taken under different conditions SHALL be reported as
incomparable rather than silently diffed.

#### Scenario: Before and after are comparable
- **WHEN** an optimization lands and the harness reruns under the recorded conditions
- **THEN** the run reports the delta against the committed baseline

#### Scenario: Environment drifted
- **WHEN** a rerun happens under a different refresh rate or throttle setting
- **THEN** the harness reports the mismatch and refuses to present the comparison as a valid delta

### Requirement: Hypotheses resolve to verdicts
Each named hypothesis SHALL be recorded as confirmed or refuted against measured
evidence — H1 multi-column reflow, H2 unkeyed diffing, H3 offscreen cost, H4
image decode — including the hypotheses the data refutes.

#### Scenario: A hypothesis is refuted
- **WHEN** measurement shows load-more cost stays flat as card count grows
- **THEN** H1 is recorded as refuted with the supporting numbers, and no multi-column change is made on its account
