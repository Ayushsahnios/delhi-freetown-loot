# OSM building footprints — slice 1 (data + loader + gate) — issue #420

Date: 2026-12-29 · branch `issue-420-osm-footprint-data`. Slice 1 of
the 3-slice plan posted on the issue: the data layer — extract,
loader, attribution, CI gate. Extrusion + gali seating (slice 2) and
the side-by-side acceptance capture (slice 3) follow in their own
PRs; nothing in the game consumes this layer yet.

## What landed

- **The extract** (`data/osm_buildings.json`, 93 KB, committed):
  closed ways tagged `building=*` from live OpenStreetMap (Overpass,
  2026-12-29) in the bazaar-core windows — CP ring blocks (87
  footprints), the Purani Dilli market core (249), the Kartavya
  Path fronts (471). Projected to local metres on the SAME frame as
  `osm_streets.json` (per-district affine fitted on named street
  ways), simplified (Douglas-Peucker 0.75 m), quantized to metres.
  `building:levels` carried where tagged (85 footprints; CP 41),
  height tags where present (6). Building relations (multipolygons)
  in the windows: none found (count query returned 0), so nothing
  was silently dropped.
- **The loader** (`scripts/osm_buildings.gd`, `OsmBuildings`):
  mirrors `OsmStreets` — `load_districts(scale)` → District/Building
  with closed rings, class, levels, height, area; geometry helpers
  (`polygon_area`, `centroid`) ready for the slice-2 extrusion.
- **ODbL attribution**: LICENSES.md row, README section, credits
  roll line — now cover building footprint geometry as well as
  street geometry.
- **CI gate** (`scripts/osm_check.gd` extension): 3 building
  districts; origin match with the street extract (frame
  consistency — a slipped frame is a slipped Delhi); every ring
  closed and 8–70,000 m²; levels bounds; count floors (60/150/300);
  levels-carry floors (70 total / 30 CP); CC seating guard
  (footprint centroids within 1 m of a gali centerline ≤ 10 —
  measured 6 of 249; a frame break parks hundreds); attribution
  line present in the JSON header.

## Frame-fit evidence (slice-2 input)

Least-squares affine per district on unique named street ways inside
each window (x = a·lon + b, y = c·lat + d):

| district | ways | m/deg lon | m/deg lat | max resid X / Y |
|---|---|---|---|---|
| connaught_place | 11 | 95,758 | 110,363 | 12.9 / 6.6 m |
| chandni_chowk | 14 | 97,915 | 108,580 | 8.5 / 9.6 m |
| rajpath | 6 | 96,572 | 109,922 | 4.8 / 3.1 m |

Residuals are way-centroid noise (the committed streets are
simplified; the live ways are not), not frame error. Seating sanity,
measured on the extract: building-centroid-to-nearest-street
distance medians 23 / 21 / 56 m — footprints sit in block interiors,
not on the roads; CC p95 is 226 m (the window's quiet south-west
corner).

## Verification

- `--headless --import .` → exit 0.
- `--headless --quit-after 5 .` → zero `SCRIPT ERROR|ERROR:`.
- OSM gate (the osm_check scene, same invocation CI uses): PASS —
  `buildings:` line in the report.
- Hygiene grep: clean.
