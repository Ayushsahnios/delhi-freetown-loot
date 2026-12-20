# OSM street rebuild — phase 1 (data + parser + attribution) — issue #346

Date: 2026-12-19 · branch `issue-346-osm-phase1`. The owner directive
of 2026-12-19 approves all 3 phases; this PR lands **Phase 1** — the
real-map foundation Phase 2 rebuilds the streets on.

## What landed

- **The extract** (`data/osm_streets.json`, 57 KB, committed): the
  district set from live OpenStreetMap (Overpass, 2026-12-19) —
  Connaught Place (102 ways: the three circles + radial roads),
  Chandni Chowk (177 ways: named galis + lanes), Rajpath (85 ways:
  Kartavya Path axis + the vista roads). Projected to local metres
  around each district origin, quantized, simplified — offline
  forever, no runtime network.
- **The parser** (`scripts/osm_streets.gd`, `OsmStreets`): loads the
  extract, stitches split ways into chains (multi-pass — the Outer
  Circle arrives as ~30 arcs in arbitrary order), detects rings, and
  hands the world builder polylines at any scale with ring metrics
  (centroid/radius/roundness). Unnamed service lanes stay individual
  (never chain together).
- **True proportions, measured** (the phase-1 acceptance):

  | CP ring | Extract radius | Real world |
  |---|---|---|
  | Inner Circle | 125 m | the colonnade ring road |
  | Middle Circle | 228 m | with a documented 228 m data gap |
  | Outer Circle | 315 m (stitched from 30 arcs) | ~630 m across — exact |

- **ODbL attribution**: LICENSES.md row, README section, in-game
  credits line — "Street geometry (c) OpenStreetMap contributors,
  ODbL."
- **CI gate** (`scenes/osm_check.tscn`): 3 districts, all three CP
  rings as rings at true radii with roundness floors, CC's galis
  (≥12 named), the Kartavya Path axis ≥700 m, scale sanity.

## Phases 2-3 (continuation)

Phase 2 swaps the district layouts onto this geometry (procedural
buildings stay ON the true street lines; perf gates stay green);
Phase 3 is the side-by-side capture + tuning. The data layer is
ready: `OsmStreets.load_districts(scale)` → polylines + rings, no
game code touches the grid yet — the rebuild lands as its own PR.

## Verification

- `--headless --import .` → exit 0, zero error lines.
- `--headless --quit-after 5 .` → exit 0, zero `SCRIPT ERROR|ERROR:`.
- OSM gate: PASS (report above); smoke unchanged (the extract is
  data-layer only until Phase 2 wires it in).
