# mind-feed Specification

## ADDED Requirements

### Requirement: Feed frame budget
The feed SHALL hold a 120Hz frame budget (8.33ms per frame) during initial
render, load-more append, filter toggle, and sustained scroll, at the card
counts a real mind reaches. Where the budget cannot be held, the change SHALL
record the measured ceiling and which layer owns it rather than quietly
accepting the drop.

#### Scenario: Sustained scroll
- **WHEN** a user scrolls a feed of many cards continuously
- **THEN** no frame exceeds the 120Hz budget, or the excess is documented with its measured cause

#### Scenario: Filter toggle on a large feed
- **WHEN** a tag filter is toggled on a large loaded feed
- **THEN** the re-render completes within the budget and cost does not scale with tiles whose rendered output is unchanged

#### Scenario: Ceiling is reported honestly
- **WHEN** an interaction cannot hold the budget after optimization
- **THEN** the measured limit is recorded with attribution to coconut, to the DOM, or to the layout mode — never reported as a pass

### Requirement: Optimizations cite measurements
Every performance change to the feed SHALL cite the measurement that justifies
it. Conventional optimizations without supporting evidence from the harness
SHALL NOT be applied, because unjustified changes cost readability and make the
before/after comparison unattributable.

#### Scenario: Convention without evidence
- **WHEN** a standard optimization is proposed but the baseline shows its target is not a bottleneck
- **THEN** the optimization is declined and the reasoning recorded

#### Scenario: Evidence-backed change
- **WHEN** an optimization lands
- **THEN** it references the specific measurement it addresses and the delta it produced
