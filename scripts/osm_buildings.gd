class_name OsmBuildings
extends Object
## OSM building-footprint loader (issue #420, slice 1): reads the
## committed OpenStreetMap building extract for the bazaar-core
## windows — the Connaught Place ring blocks, the Purani Dilli
## market core, the Kartavya Path fronts — and hands the world
## builder closed footprint rings in metres at a chosen scale, with
## the OSM building:levels / height tags carried where present.
##
## The extract is data/osm_buildings.json, baked offline on the same
## local-metre frame as osm_streets.json (district origins match, so
## a footprint and its gali read in one coordinate space) — no
## network at runtime. ODbL attribution lives in README, LICENSES.md
## and the credits roll. Slice 2 extrudes and seats these on the gali
## grid; nothing in the game consumes this layer yet.

const EXTRACT_PATH := "res://data/osm_buildings.json"


## One district's building set, in local metres (pre-scale).
class District:
	var name := ""
	var origin_lat := 0.0
	var origin_lon := 0.0
	var window := Rect2()
	var buildings: Array = []
	var extent := Vector2.ZERO


## One footprint: a closed ring, the first point repeated at the end
## (the osm_streets convention). levels/height are 0 when OSM did
## not tag them — slice 2's class heuristics fill those in.
class Building:
	var name := ""
	var cls := "yes"
	var levels := 0
	var height := 0.0
	var area := 0.0
	var pts: Array[Vector2] = []


static func load_districts(scale := 1.0) -> Array:
	var f := FileAccess.open(EXTRACT_PATH, FileAccess.READ)
	if f == null:
		push_error("osm_buildings.gd: extract missing at " + EXTRACT_PATH)
		return []
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY \
			or not parsed.has("districts"):
		push_error("osm_buildings.gd: extract is not the expected shape")
		return []
	var out: Array = []
	for d in parsed["districts"]:
		var dist := District.new()
		dist.name = String(d.get("name", ""))
		dist.origin_lat = float(d.get("origin", [0, 0])[0])
		dist.origin_lon = float(d.get("origin", [0, 0])[1])
		var win: Array = d.get("window", [0, 0, 0, 0])
		dist.window = Rect2(Vector2(win[0], win[2]),
				Vector2(win[1] - win[0], win[3] - win[2]))
		dist.buildings = _buildings_from(d.get("buildings", []), scale)
		dist.extent = _extent(dist.buildings)
		out.append(dist)
	return out


## Parse + scale one district's footprint array.
static func _buildings_from(arr: Array, scale: float) -> Array:
	var out: Array = []
	for b in arr:
		var pts_in: Array = b.get("pts", [])
		if pts_in.size() < 4:
			continue   # not a closed ring (3 distinct + the closing dup)
		var pts: Array[Vector2] = []
		for p in pts_in:
			pts.append(Vector2(float(p[0]) * scale, float(p[1]) * scale))
		var bld := Building.new()
		bld.name = String(b.get("name", ""))
		bld.cls = String(b.get("class", "yes"))
		bld.levels = int(b.get("levels", 0))
		bld.height = float(b.get("h", 0.0))
		bld.area = polygon_area(pts)
		bld.pts = pts
		out.append(bld)
	return out


## Bounding extent of a district's footprints (half-extents, metres).
static func _extent(buildings: Array) -> Vector2:
	var min_p := Vector2(INF, INF)
	var max_p := Vector2(-INF, -INF)
	for b in buildings:
		for p: Vector2 in b.pts:
			min_p = min_p.min(p)
			max_p = max_p.max(p)
	if min_p.x == INF:
		return Vector2.ZERO
	return (max_p - min_p) / 2.0


## Shoelace area of a closed ring (the last point repeats the first).
static func polygon_area(pts: Array[Vector2]) -> float:
	if pts.size() < 4:
		return 0.0
	var s := 0.0
	for i in range(pts.size() - 1):
		s += pts[i].x * pts[i + 1].y - pts[i + 1].x * pts[i].y
	return absf(s) / 2.0


## Mean of a ring's distinct vertices (the closing dup excluded).
static func centroid(pts: Array[Vector2]) -> Vector2:
	if pts.is_empty():
		return Vector2.ZERO
	var c := Vector2.ZERO
	var n := pts.size() - 1 if pts.size() > 1 \
			and pts[0] == pts[pts.size() - 1] else pts.size()
	for i in range(n):
		c += pts[i]
	return c / float(maxi(1, n))
