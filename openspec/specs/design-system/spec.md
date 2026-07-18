# design-system Specification

## Purpose
TBD - created by archiving change build-haxe-mymind-client. Update Purpose after archive.
## Requirements
### Requirement: Single-file design system
All theme tokens and component styling SHALL live in `uno.config.ts` (theme +
shortcuts per design.md D2). Views SHALL carry only utility/shortcut class
names; the repo SHALL contain no component CSS files (one small global CSS file
for font imports and base resets is permitted).

#### Scenario: Token change propagates
- **WHEN** the accent color is changed in `uno.config.ts`
- **THEN** buttons, chips, and focus states all reflect it after rebuild with no other file touched

### Requirement: Light and dark themes
The system SHALL style both themes via a `dark` class on the document root using
the palette in design.md D2, toggled in settings and persisted to
`localStorage("mymind-theme")`, defaulting to the OS preference.

#### Scenario: Theme persistence
- **WHEN** a user selects dark mode and reloads
- **THEN** the app renders dark before first paint (no flash of the wrong theme)

### Requirement: Utility extraction from Haxe sources
UnoCSS SHALL be configured to extract class names from `src/**/*.hx`; any
dynamically composed class SHALL be safelisted.

#### Scenario: hxx class emitted
- **WHEN** a view uses `class="chip"` inside an hxx template
- **THEN** the generated stylesheet contains the `chip` shortcut styles

### Requirement: Masonry primitive
A `masonry` shortcut SHALL implement the responsive column layout (1/2/3/4
columns at mobile/sm/lg/xl) with `break-inside-avoid` children, matching the
proven grid rhythm (12–20px gaps).

#### Scenario: Responsive columns
- **WHEN** the viewport crosses the lg breakpoint
- **THEN** the feed reflows from 2 to 3 columns without JS involvement

