// Harness entry. Loads the same generated sheet as main.js — an unstyled feed
// has no masonry and would measure nothing.
import './uno.gen.css'
import './perf.js'
// After perf.js: the driver reads `window.perf`, which the harness installs on
// mount during that import.
import './perf-drive.js'
