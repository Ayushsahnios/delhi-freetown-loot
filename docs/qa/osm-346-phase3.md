# OSM rebuild — phase 3 closeout (issue #346)

Phase 3 slice 3: the acceptance evidence. Phase 1 landed the extract +
parser (PR #411), phase 2 the CP ring rebuild + ring traffic (#413,
#414), phase 3 slices 1-2 the Chandni galis and the Kartavya Path
axis (#415, #416). This slice closes the issue's acceptance bar:
"street layout matches real map proportions in side-by-side capture;
perf gate green."

## What landed

- **Side-by-side acceptance capture**
  (docs/screenshots/osm346/side-by-side.png): three rows — Connaught
  Place, Chandni Chowk, Kartavya Path — each showing the REAL extract
  geometry (north up, true metres) next to the IN-GAME street
  centrelines (north up, map metres). Both panels use the same axis
  convention, so an identical figure on both sides is the proportion
  proof. Tool: scenes/osm_compare.tscn, run under xvfb-run with the
  opengl3 driver (never headless — same rule as screenshot.tscn).
- **Minimap street lines** (issue #346 phase 3): Chandni Chowk's
  galis and the Kartavya Path axis + Vijay Chowk outline join the CP
  rings on the live minimap (scripts/minimap.gd set_polylines +
  _seg_w; accessors in osm_chandni.gd / osm_rajpath.gd). The rebuilt
  districts read as streets on the map, not dead space.
- **CI proportion guard**: scripts/osm_check.gd now also compares the
  in-game CP ring radii ratios against the extract — ratios are
  scale-free, so they must carry through the map-scale rebuild:
  - CP Inner/outer ratio: extract 0.395 vs in-game 0.395
  - CP Middle/outer ratio: extract 0.722 vs in-game 0.722

## Peak-density perf gates (first-hand this run)

Rush hour 08:30 (day_t 0.35417), clear weather pinned, 240 frames,
budget 22 ms, player teleported into each rebuilt district:

| gate            | player tp     | avg_ms | p95_ms | verdict |
|-----------------|---------------|--------|--------|---------|
| CP rings        | (-17, -17)    | 14.12  | 21.77  | PASS    |
| Chandni galis   | (-155, 75)    | 12.58  | 18.09  | PASS    |
| Kartavya axis   | (-109, -109)  | 10.13  | 13.73  | PASS    |

## Honest notes

- The CP in-game panel draws the three built rings (regularized to
  each ring's mean radius — the stitching-gap wobble is documented in
  osm_check's roundness floors); the extract's radial approaches read
  as the surrounding grid streets. The radii RATIOS are the carried
  proportions, now guarded in CI.
- Deferred polish (not acceptance-blocking): re-seating bazaar stall
  flavor onto the real gali geometry; traffic/walkers on the galis and
  the axis promenade.

## Verification (first-hand this run, before push)

- Godot 4.7.2 headless `--import .`: exit 0
- headless `--quit-after 5 .`: zero lines matching SCRIPT ERROR/ERROR:
- hygiene grep for address-like strings and credential words
  (excl. .git/.godot/.github/build/.agent): zero matches
- osm_check gate: PASS (fails=0), including the new proportion guard
