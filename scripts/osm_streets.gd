class_name OsmStreets
extends Object
## OSM street data loader (issue #346, phase 1): reads the committed
## OpenStreetMap extract for the district set (Connaught Place circles,
## Chandni Chowk galis, the Rajpath/Kartavya Path axis), stitches the
## split ways into chains, and hands the world builder polylines in
## metres at a chosen scale — with the rings pre-detected so CP's
## double-circle geometry is one-glance usable.
##
## The extract is data/osm_streets.json, baked offline — no network at
## runtime. ODbL attribution lives in README, LICENSES.md and the
## credits roll.

const EXTRACT_PATH := "res://data/osm_streets.json"


## One district's road set, in local metres (pre-scale).
class District:
	var name := ""
	var origin_lat := 0.0
	var origin_lon := 0.0
	var roads: Array = []   ## [{name, cls, closed, pts: Array[Vector2]}]
	var extent := Vector2.ZERO


static func load_districts(scale := 1.0) -> Array:
	var f := FileAccess.open(EXTRACT_PATH, FileAccess.READ)
	if f == null:
		push_error("osm_streets.gd: extract missing at " + EXTRACT_PATH)
		return []
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY \
			or not parsed.has("districts"):
		push_error("osm_streets.gd: extract is not the expected shape")
		return []
	var out: Array = []
	for d in parsed["districts"]:
		var dist := District.new()
		dist.name = String(d.get("name", ""))
		dist.origin_lat = float(d.get("origin", [0, 0])[0])
		dist.origin_lon = float(d.get("origin", [0, 0])[1])
		var roads := _roads_from(d.get("ways", []), scale)
		dist.roads = roads
		dist.extent = _extent(roads)
		out.append(dist)
	return out


## Stitch + convert: same-named open ways chain into one polyline (the
## Outer Circle arrives as a dozen segments); closed ways stay rings.
static func _roads_from(ways: Array, scale: float) -> Array:
	var chains: Dictionary = {}
	var order: Array = []
	var pending: Array = []   ## [key, pts] awaiting a chain partner
	var unnamed := 0
	for w in ways:
		var pts_in: Array = w.get("pts", [])
		if pts_in.size() < 2:
			continue
		var pts: Array[Vector2] = []
		for p in pts_in:
			pts.append(Vector2(float(p[0]) * scale, float(p[1]) * scale))
		var key := String(w.get("name", ""))
		if key == "":
			## Unnamed service lanes never chain with each other — each
			## keeps its own lane under a synthetic key.
			unnamed += 1
			key = "#%d" % unnamed
		var closed: bool = bool(w.get("closed", false))
		if closed:
			if not chains.has(key):
				order.append(key)
				chains[key] = {"name": key, "cls": String(w.get(
						"class", "")), "closed": true, "pts": pts}
			else:
				_chains_append(chains[key], pts)
			continue
		if not chains.has(key):
			order.append(key)
			chains[key] = {"name": key, "cls": String(w.get("class",
					"")), "closed": false, "pts": pts}
		else:
			if not _chains_append(chains[key], pts):
				pending.append([key, pts])
	# Multi-pass stitching (issue #346): the circles arrive as arcs in
	# arbitrary order — sweep the leftovers until nothing more chains.
	var grew := true
	while grew:
		grew = false
		var still: Array = []
		for item in pending:
			var key2: String = item[0]
			var pts2: Array[Vector2] = item[1]
			if chains.has(key2) \
					and _chains_append(chains[key2], pts2):
				grew = true
			else:
				still.append(item)
		pending = still
	# A stitched chain whose ends (nearly) meet is a ring — the CP
	# circles arrive as split arcs, so the closure budget scales with
	# the chain's own length (a 2 km arterial is never a ring; a 400 m
	# circle with a 40 m data gap is).
	var roads: Array = []
	for key in order:
		var r: Dictionary = chains[key]
		var pts: Array[Vector2] = r["pts"]
		if not r["closed"] and pts.size() > 6:
			var chain_len := 0.0
			for i in range(pts.size() - 1):
				chain_len += pts[i].distance_to(pts[i + 1])
			var gap := pts[0].distance_to(pts[pts.size() - 1])
			## Named circles get a wider closure budget — the Middle
			## Circle's extract carries a real 228 m data gap, and a
			## "Circle" with an arc missing is still a circle; unnamed
			## chains stay strict so arterials never read as rings.
			var budget := 0.08
			if String(r["name"]).findn("circle") >= 0:
				budget = 0.25
			if gap < maxf(12.0, chain_len * budget):
				r["closed"] = true
		roads.append(r)
	return roads


## Endpoint-chain two polylines (any orientation). True when the
## segment actually attached.
static func _chains_append(chain: Dictionary, pts: Array[Vector2]) -> bool:
	var cur: Array[Vector2] = chain["pts"]
	var head := cur[0]
	var tail := cur[cur.size() - 1]
	if head.distance_to(pts[0]) < 14.0:
		# New segment runs INTO the current head.
		for i in range(pts.size() - 1, -1, -1):
			cur.push_front(pts[i])
	elif tail.distance_to(pts[0]) < 14.0:
		for p in pts:
			cur.append(p)
	elif tail.distance_to(pts[pts.size() - 1]) < 14.0:
		for i in range(pts.size() - 1, -1, -1):
			cur.append(pts[i])
	elif head.distance_to(pts[pts.size() - 1]) < 14.0:
		for p in pts:
			cur.push_front(p)
	else:
		return false
	return true


## Bounding extent of a district's roads (half-extents, metres).
static func _extent(roads: Array) -> Vector2:
	var min_p := Vector2(INF, INF)
	var max_p := Vector2(-INF, -INF)
	for r in roads:
		for p: Vector2 in r["pts"]:
			min_p = min_p.min(p)
			max_p = max_p.max(p)
	if min_p.x == INF:
		return Vector2.ZERO
	return (max_p - min_p) / 2.0


## Ring metrics for closed roads: centroid, mean radius, roundness
## (1.0 = a perfect circle). The CP circles gate on these.
static func ring_metrics(road: Dictionary) -> Dictionary:
	if not bool(road.get("closed", false)):
		return {}
	var pts: Array[Vector2] = road["pts"]
	if pts.size() < 8:
		return {}
	var c := Vector2.ZERO
	for p in pts:
		c += p
	c /= float(pts.size())
	var r_mean := 0.0
	var r_min := INF
	var r_max := 0.0
	for p in pts:
		var r := p.distance_to(c)
		r_mean += r
		r_min = minf(r_min, r)
		r_max = maxf(r_max, r)
	r_mean /= float(pts.size())
	var roundness: float = 1.0 - (r_max - r_min) / maxf(r_mean, 0.001)
	return {"center": c, "radius": r_mean, "roundness": clampf(
			roundness, 0.0, 1.0), "pts": pts.size()}


static func find_ring(district, name_contains: String) -> Dictionary:
	## First closed road whose name contains the needle.
	for r in district.roads:
		if bool(r.get("closed", false)) \
				and String(r.get("name", "")).findn(name_contains) >= 0:
			return r
	return {}


static func find_named(district, name_contains: String) -> Dictionary:
	for r in district.roads:
		if String(r.get("name", "")).findn(name_contains) >= 0:
			return r
	return {}
