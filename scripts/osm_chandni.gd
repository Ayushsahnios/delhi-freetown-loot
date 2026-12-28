extends RefCounted
## OSM Chandni Chowk rebuild (issue #346, phase 3 slice 1): the old-city
## market district on the real extract geometry — the main Chandni Chowk
## bazaar street at its true near-east-west tilt, the named galis
## (Paranthe Wali Gali, Kinari Bazar, Jogiwara, Maliwara, Kucha Rehman…)
## and the unnamed service kuchas, all at their real angles and relative
## lengths from data/osm_streets.json, replacing the axis-aligned grid
## across the reserved 3x3 block core in the south-west corner.
## Street WIDTHS follow the real OSM highway class, mapped to map street
## classes (tertiary = the 12 m grid road class, residential galis and
## service kuchas narrow) — the same width policy as the CP rings.
## Procedural market blocks (beveled masses, de-box directive) seat in
## the leftover cells between galis. Grid, traffic, jams and walkers get
## the carve-out mask so the district owns its space, CP-style.
const OsmStreets := preload("res://scripts/osm_streets.gd")
const Roads := preload("res://scripts/roads.gd")
const MeshTools := preload("res://scripts/meshtools.gd")

## Core window in extract metres, centred on the main street's
## arc-length midpoint: the tight bazaar cluster the district rebuilds.
const WINDOW := 620.0
## Map half-extent of the rebuilt network (region centre to street end).
const REGION_HALF := 61.0
## Carve-out: one circle over the 3x3 block core — grid spans clip,
## crossings drop, traffic never spawns, walkers gate at the edge.
const MASK_R := 92.5
const STREET_Y := 0.05
const GROUND_Y := 0.02
## Width by real OSM class, mapped to map street classes (grid ROAD for
## the tertiary bazaar streets; galis and kuchas read narrow).
const WIDTHS := {"tertiary": 12.0, "unclassified": 7.0,
		"residential": 4.0, "service": 2.5}
const EARTH := Color(0.62, 0.55, 0.42)
const CREAM := Color(0.93, 0.88, 0.76)
const OCHRE := Color(0.82, 0.66, 0.45)
const RED := Color(0.68, 0.38, 0.24)
const GREY := Color(0.70, 0.68, 0.62)
## Gali life (issue #418): stall seating on the real geometry — seats
## every STALL_STEP metres of arc on the wide bazaar streets only (the
## 4 m galis and 2.5 m kuchas stay walking lanes), capped for the
## merged-mesh budget.
const STALL_STEP := 7.5
const STALL_CAP := 44
const HAWKER_EVERY := 2


## Selected + clipped + scaled street set in map coordinates: [{"name",
## "cls", "pts": Array[Vector2]}] — or {} when the extract is missing.
static var _lay_cache := {}


static func _layout() -> Dictionary:
	var districts: Array = OsmStreets.load_districts(1.0)
	if districts.size() < 2:
		push_error("osm_chandni.gd: extract missing — galis not built")
		return {}
	var cc = districts[1]
	if String(cc.name) != "chandni_chowk":
		for dist in districts:
			if String(dist.name) == "chandni_chowk":
				cc = dist
	# The main bazaar street: the longest way named "Chandni Chowk".
	var main: Dictionary = {}
	var best_len := -1.0
	for r: Dictionary in cc.roads:
		if String(r.get("name", "")) == "Chandni Chowk":
			var l := _poly_len(r["pts"])
			if l > best_len:
				best_len = l
				main = r
	if main.is_empty():
		push_error("osm_chandni.gd: main Chandni Chowk street missing")
		return {}
	var mid := _arc_mid(main["pts"])
	var half := WINDOW / 2.0
	var s := REGION_HALF / half * (WINDOW / (WINDOW + 8.0))
	var ways: Array = []
	for r: Dictionary in cc.roads:
		for frag in _clip_window(r["pts"], mid, half):
			if _poly_len(frag) < 18.0:
				continue
			var pts: Array[Vector2] = []
			for p: Vector2 in frag:
				pts.append(Vector2((p.x - mid.x) * s,
						(p.y - mid.y) * s))
			ways.append({"name": String(r.get("name", "")),
					"cls": String(r.get("cls", "")), "pts": pts})
	if ways.is_empty():
		push_error("osm_chandni.gd: no galis in the core window")
		return {}
	_lay_cache = {"ways": ways, "scale": s, "mid": mid, "half": half}
	return _lay_cache


## Grid carve-out mask for roads.gd / traffic.gd / pedestrians.gd.
static func grid_masks(center: Vector3) -> Array:
	return [{"c": Vector2(center.x, center.z), "r": MASK_R}]


## Chandni Chowk street lines for the minimap (issue #346 phase 3):
## every gali and the main bazaar street, in world coordinates.
static func minimap_polylines(center: Vector3) -> Array:
	var lay := _layout()
	if lay.is_empty():
		return []
	var c2 := Vector2(center.x, center.z)
	var out: Array = []
	for w: Dictionary in lay["ways"]:
		var world: Array[Vector2] = []
		for p: Vector2 in w["pts"]:
			world.append(c2 + p)
		out.append({"pts": world,
				"w": WIDTHS.get(String(w["cls"]), 3.0)})
	return out



## Gali life A (issue #418): stall seats on the real gali polylines.
## Rows line the wide bazaar streets (tertiary/unclassified) — the
## offset from the centreline is half the OSM class width plus the
## counter's half-depth, so counters kiss the street edge, never float
## mid-street. A facing pair seats at every position (one per side;
## junction-blocked sides are skipped so no counter blocks a crossing
## lane's mouth). Narrow galis get no stalls — they are the walking
## lanes. Every HAWKER_EVERY-th seat carries a vendor.
static func stall_anchors(center: Vector3) -> Array:
	var lay := _layout()
	if lay.is_empty():
		return []
	var c2 := Vector2(center.x, center.z)
	var ways: Array = lay["ways"]
	var out: Array = []
	for wi in ways.size():
		var w: Dictionary = ways[wi]
		var cls := String(w["cls"])
		if cls != "tertiary" and cls != "unclassified":
			continue
		var hw: float = WIDTHS.get(cls, 3.0) / 2.0
		var depth := 4.2 if cls == "tertiary" else 3.0
		var half := depth / 2.0 + 0.25
		var pts: Array[Vector2] = w["pts"]
		var acc := 0.0
		var next_at := 4.0
		for i in range(pts.size() - 1):
			var p0: Vector2 = pts[i]
			var p1: Vector2 = pts[i + 1]
			var seg := p0.distance_to(p1)
			if seg < 0.05:
				continue
			var tangent := (p1 - p0) / seg
			while acc + seg >= next_at and out.size() < STALL_CAP:
				var t := (next_at - acc) / seg
				var at := p0 + (p1 - p0) * t
				for side in [1.0, -1.0]:
					if out.size() >= STALL_CAP:
						break
					_seat_side(ways, wi, at, tangent, side, half,
						depth, c2, out)
				next_at += STALL_STEP
			acc += seg
	return out


## One seat attempt on one side of a gali (issue #418): dropped whole
## when the seat lands on any other gali's strip — junction mouths
## stay clear so no counter blocks a crossing lane.
static func _seat_side(ways: Array, wi: int, at: Vector2,
	tangent: Vector2, side: float, half: float, depth: float,
	c2: Vector2, out: Array) -> void:
	var fwd := Vector2(-tangent.y, tangent.x) * side
	var pos2 := at + fwd * half
	for oj in ways.size():
		if oj == wi:
			continue
		var ohw: float = WIDTHS.get(
			String(ways[oj]["cls"]), 3.0) / 2.0
		if _near_poly(pos2, ways[oj]["pts"], ohw + 2.2):
			return
	out.append({"pos": Vector3(c2.x + pos2.x, 0.0,
		c2.y + pos2.y), "fwd": fwd, "depth": depth,
		"idx": out.size()})


## Vendor posts for the seated stalls (pedestrians.gd station_hawkers):
## one per HAWKER_EVERY-th anchor, facing across the gali.
static func hawker_spots(center: Vector3) -> Array:
	var anchors := stall_anchors(center)
	var out: Array = []
	for i in range(0, anchors.size(), HAWKER_EVERY):
		var a: Dictionary = anchors[i]
		var fwd: Vector2 = a["fwd"]
		out.append({"pos": a["pos"],
			"face": Vector3(fwd.x, 0.0, fwd.y)})
	return out


## Gali life A (issue #418): walker lanes on the real geometry —
## narrow galis get an edge lane each side (packed-earth footway at
## half-width + 0.8 m); the wide stall streets get a mid-roadway lane
## each side, where bazaar shoppers amble between the stall rows.
## Polylines in world coordinates with per-vertex cumulative lengths.
static func gali_walk_lanes(center: Vector3) -> Array:
	var lay := _layout()
	if lay.is_empty():
		return []
	var c2 := Vector2(center.x, center.z)
	var out: Array = []
	for w: Dictionary in lay["ways"]:
		var cls := String(w["cls"])
		var hw: float = WIDTHS.get(cls, 3.0) / 2.0
		var off := 1.5 if cls == "tertiary" or cls == "unclassified" \
			else hw + 0.8
		var pts: Array[Vector2] = w["pts"]
		if pts.size() < 2:
			continue
		for side in [1.0, -1.0]:
			var lane_pts: Array[Vector3] = []
			var cum: Array = []
			var acc := 0.0
			for i in pts.size():
				# per-vertex offset on the averaged adjacent-segment
				# normal, so curved galis get smooth edge lanes
				var n := Vector2.ZERO
				if i > 0:
					var d0 := pts[i] - pts[i - 1]
					if d0.length() > 0.05:
						n += Vector2(-d0.y, d0.x).normalized()
				if i < pts.size() - 1:
					var d1 := pts[i + 1] - pts[i]
					if d1.length() > 0.05:
						n += Vector2(-d1.y, d1.x).normalized()
				if n.length() < 0.05:
					continue
				n = n.normalized() * (off * side)
				var wp := c2 + pts[i] + n
				if not lane_pts.is_empty() and Vector2(
					wp.x - lane_pts[-1].x,
					wp.y - lane_pts[-1].z).length() < 0.35:
					continue
				if not lane_pts.is_empty():
					acc += Vector2(wp.x - lane_pts[-1].x,
						wp.y - lane_pts[-1].z).length()
				lane_pts.append(Vector3(wp.x, 0.0, wp.y))
				cum.append(acc)
			if lane_pts.size() >= 2 and acc > 12.0:
				out.append({"pts": lane_pts, "cum": cum, "len": acc})
	return out


## The old-city district: market ground, true-proportion gali strips
## and procedural market blocks — one untiered Node3D (two meshes).
static func build_chandni(center: Vector3, asphalt_mat: StandardMaterial3D) -> Node3D:
	var root := Node3D.new()
	root.name = "OsmChandniDistrict"
	var lay := _layout()
	if lay.is_empty():
		return root
	var ways: Array = lay["ways"]
	var c2 := Vector2(center.x, center.z)

	# --- market ground: packed-earth floor the galis cut through, plus
	# the gali strips themselves — two surfaces, one untiered mesh.
	var gb := {"pos": PackedVector3Array(), "nrm": PackedVector3Array(),
			"uv": PackedVector2Array(), "idx": PackedInt32Array()}
	_ground(gb, c2)
	var b := {"pos": PackedVector3Array(), "nrm": PackedVector3Array(),
			"uv": PackedVector2Array(), "idx": PackedInt32Array()}
	for w: Dictionary in ways:
		var hw: float = WIDTHS.get(String(w["cls"]), 3.0) / 2.0
		var pts: Array[Vector2] = w["pts"]
		var acc := 0.0
		for i in range(pts.size() - 1):
			var p0: Vector2 = pts[i]
			var p1: Vector2 = pts[i + 1]
			var d := (p1 - p0)
			if d.length() < 0.05:
				continue
			var n := Vector2(-d.y, d.x).normalized() * hw
			var a := c2 + p0
			var bb := c2 + p1
			_quad(b, a + n, a - n, bb - n, bb + n, acc,
					acc + d.length())
			acc += d.length()

	# --- procedural market blocks between the galis: beveled masses
	# (de-box directive) on a jittered cell grid, skipping any footprint
	# that touches a street; market palette, varied heights.
	var gm := MeshTools.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261228
	var road_hw: Array = []
	for w: Dictionary in ways:
		road_hw.append(WIDTHS.get(String(w["cls"]), 3.0) / 2.0)
	var cell := 13.0
	var pal := [CREAM, OCHRE, RED, GREY]
	var built := 0
	var ix := -4
	while ix <= 4:
		var iz := -4
		while iz <= 4:
			var px: float = ix * cell + rng.randf_range(-1.5, 1.5)
			var pz: float = iz * cell + rng.randf_range(-1.5, 1.5)
			var fs := rng.randf_range(4.0, 6.5)
			var ok := true
			for wi in ways.size():
				var hw2: float = road_hw[wi] + 3.2 + fs * 0.71
				if _near_poly(Vector2(px, pz), ways[wi]["pts"], hw2):
					ok = false
					break
			if ok and built < 68:
				var h := rng.randf_range(6.0, 15.0)
				gm.add_bev_box(Vector3(fs, h, fs),
						Vector3(center.x + px, h / 2.0, center.z + pz),
						0.55, pal[rng.randi() % pal.size()])
				if rng.randf() < 0.25:
					gm.add_bev_box(Vector3(fs * 0.55, 2.2, fs * 0.55),
							Vector3(center.x + px, h + 1.1, center.z + pz),
							0.4, GREY)
				built += 1
			iz += 1
		ix += 1
	# --- gali life A (issue #418): khoka stall rows seated on the real
	# gali polylines — beveled counters, striped awnings on poles and
	# produce stacks (de-box vocabulary), yawed to each gali's angle,
	# offset half-width + counter half-depth from the centreline so
	# counters kiss the street edge (stall anchors share the geometry
	# with the vendors and walker lanes).
	var anchors := stall_anchors(center)
	var woods := [Color(0.55, 0.40, 0.26), Color(0.48, 0.34, 0.22),
			Color(0.60, 0.44, 0.28)]
	var stripes := [Color(0.92, 0.30, 0.22), Color(0.95, 0.90, 0.80)]
	var produce_cols := [Color(0.95, 0.55, 0.10), Color(0.90, 0.20, 0.20),
			Color(0.25, 0.65, 0.25), Color(0.95, 0.85, 0.30)]
	var pole_col := Color(0.35, 0.25, 0.16)
	var fabric_cols := [Color(0.85, 0.20, 0.45), Color(0.15, 0.55, 0.60),
			Color(0.95, 0.65, 0.15)]
	var spice_cols := [Color(0.90, 0.65, 0.10), Color(0.75, 0.20, 0.10),
			Color(0.35, 0.55, 0.20)]
	var wheel_col := Color(0.30, 0.18, 0.10)
	for a: Dictionary in anchors:
		var pos: Vector3 = a["pos"]
		var fwd: Vector2 = a["fwd"]
		var depth: float = a["depth"]
		var yaw := atan2(-fwd.x, fwd.y)
		var ai: int = a["idx"]
		var f3 := Vector3(fwd.x, 0.0, fwd.y)
		var t3 := Vector3(fwd.y, 0.0, -fwd.x)
		gm.add_bev_box(Vector3(2.6, 2.2, depth),
				Vector3(pos.x, 1.1, pos.z), 0.35, woods[ai % 3], yaw)
		var ax := pos + f3 * 0.45
		for s2 in 2:
			gm.add_bev_box(Vector3(3.0, 0.16, depth * 0.55),
					ax + f3 * ((s2 - 0.5) * depth * 0.5)
							+ Vector3(0.0, 2.55, 0.0),
					0.04, stripes[(ai + s2) % 2], yaw)
		for c2i in 2:
			var pc := pos + f3 * (depth / 2.0 - 0.2) \
					+ t3 * (1.3 if c2i == 0 else -1.3)
			gm.add_bev_box(Vector3(0.16, 2.8, 0.16),
					Vector3(pc.x, 1.4, pc.z), 0.05, pole_col, yaw)
		# Gali life B (issue #419) slice 1: per-stall typologies —
		# sabzi produce stacks, fabric stalls with stacked cloth
		# bolts and a front drape, spice stalls with sack mounds,
		# and compact street-food carts with wheels at the counter
		# ends. Deterministic roll per anchor index.
		var typ := ai % 4
		if typ == 0:
			for g2 in 2:
				var gc := pos - f3 * 0.25 \
						+ t3 * (0.6 if g2 == 0 else -0.6)
				gm.add_bev_box(Vector3(1.0, 0.5, 0.9),
						Vector3(gc.x, 2.45, gc.z), 0.08,
						produce_cols[(ai + g2) % 4], yaw)
		elif typ == 1:
			var bolt := CylinderMesh.new()
			bolt.top_radius = 0.16
			bolt.bottom_radius = 0.16
			bolt.height = 1.05
			bolt.radial_segments = 6
			for b2 in 4:
				var row := b2 % 3
				var bp := pos + f3 * (-0.3 + 0.3 * row) \
						+ t3 * (-0.45 + 0.45 * row) \
						+ Vector3(0.0,
								2.36 + (0.32 if b2 == 3 else 0.0), 0.0)
				gm.add_mesh(bolt,
						Transform3D(Basis(f3, t3, Vector3.UP), bp),
						fabric_cols[b2 % 3])
			var drape := BoxMesh.new()
			drape.size = Vector3(0.95, 0.7, 0.06)
			gm.add_mesh(drape,
						Transform3D(Basis(Vector3.UP, yaw),
								pos + f3 * (depth / 2.0 + 0.04)
									+ Vector3(0.0, 1.8, 0.0)),
						fabric_cols[(ai + 1) % 3])
		elif typ == 2:
			var sack := SphereMesh.new()
			sack.radius = 0.5
			sack.height = 1.0
			sack.radial_segments = 6
			sack.rings = 4
			for s3i in 3:
				var sp := pos - f3 * 0.2 \
						+ t3 * (-0.55 + 0.55 * s3i)
				gm.add_mesh(sack,
						Transform3D(Basis().scaled(
								Vector3(0.6, 0.52, 0.6)),
								sp + Vector3(0.0, 2.45, 0.0)),
						spice_cols[s3i])
		else:
			var wheel := CylinderMesh.new()
			wheel.top_radius = 0.34
			wheel.bottom_radius = 0.34
			wheel.height = 0.09
			wheel.radial_segments = 8
			for w2 in 2:
				var wpos := pos + f3 * 0.12 \
						+ t3 * (1.55 if w2 == 0 else -1.55) \
						+ Vector3(0.0, 0.36, 0.0)
				gm.add_mesh(wheel,
						Transform3D(Basis(Vector3.UP, f3, t3),
								wpos), wheel_col)
	root.add_child(gm.build_node())
	print("[osm-chandni] district tris=%d stalls=%d lanes=ok" % [gm.tris,
			anchors.size()])

	var am := ArrayMesh.new()
	_surface(am, gb, MeshTools.shared_material(EARTH))
	_surface(am, b, asphalt_mat)
	var roads_mi := MeshInstance3D.new()
	roads_mi.mesh = am
	roads_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(roads_mi)
	return root


## Segment-point distance below `tol` — footprint/street overlap test.
static func _near_poly(p: Vector2, pts: Array[Vector2], tol: float) -> bool:
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var d: Vector2 = pts[i + 1] - a
		var l2 := d.length_squared()
		var t := 0.0
		if l2 > 0.0001:
			t = clampf((p - a).dot(d) / l2, 0.0, 1.0)
		var closest := a + d * t
		if p.distance_to(closest) < tol:
			return true
	return false


static func _poly_len(pts: Array[Vector2]) -> float:
	var l := 0.0
	for i in range(pts.size() - 1):
		l += pts[i].distance_to(pts[i + 1])
	return l


## Arc-length midpoint of a polyline (the bazaar core's window centre).
static func _arc_mid(pts: Array[Vector2]) -> Vector2:
	var total := _poly_len(pts)
	var acc := 0.0
	for i in range(pts.size() - 1):
		var seg := pts[i].distance_to(pts[i + 1])
		if acc + seg >= total / 2.0:
			var t := (total / 2.0 - acc) / maxf(seg, 0.001)
			return pts[i] + (pts[i + 1] - pts[i]) * t
		acc += seg
	return pts[pts.size() / 2]


## Fragments of a polyline inside the window square (metres, extract
## coordinates, centred on `mid`).
static func _clip_window(pts: Array[Vector2], mid: Vector2,
		half: float) -> Array:
	var out: Array = []
	var cur: Array[Vector2] = []
	for p: Vector2 in pts:
		if absf(p.x - mid.x) <= half and absf(p.y - mid.y) <= half:
			cur.append(p)
		else:
			if cur.size() >= 2:
				out.append(cur)
			cur = []
	if cur.size() >= 2:
		out.append(cur)
	return out


## One up-facing quad in the asphalt bucket (winding matches
## roads.gd / osm_city.gd so the material lights identically).
static func _quad(b: Dictionary, p0: Vector2, p1: Vector2, p2: Vector2,
		p3: Vector2, u0: float, du: float) -> void:
	var base: int = b["pos"].size()
	var u1 := (u0 + du) / Roads.TILE_U
	var ua := u0 / Roads.TILE_U
	var pts := [p0, p1, p2, p3]
	var uvs := [Vector2(ua, 0.0), Vector2(u1, 0.0),
			Vector2(u1, 1.0), Vector2(ua, 1.0)]
	for i in 4:
		b["pos"].append(Vector3(pts[i].x, STREET_Y, pts[i].y))
		b["nrm"].append(Vector3.UP)
		b["uv"].append(uvs[i])
	b["idx"].append_array(PackedInt32Array(
			[base, base + 2, base + 1, base, base + 3, base + 2]))


## Market floor: one up-facing quad in the earth bucket.
static func _ground(gb: Dictionary, c2: Vector2) -> void:
	var e := REGION_HALF + 4.0
	var base: int = gb["pos"].size()
	var pts := [Vector2(-e, -e), Vector2(e, -e), Vector2(e, e),
			Vector2(-e, e)]
	for i in 4:
		gb["pos"].append(Vector3(c2.x + pts[i].x, GROUND_Y,
				c2.y + pts[i].y))
		gb["nrm"].append(Vector3.UP)
		gb["uv"].append(pts[i] / 8.0)
	gb["idx"].append_array(PackedInt32Array(
			[base, base + 2, base + 1, base, base + 3, base + 2]))


static func _surface(am: ArrayMesh, b: Dictionary, mat: Material) -> void:
	if b["idx"].is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = b["pos"]
	arrays[Mesh.ARRAY_NORMAL] = b["nrm"]
	arrays[Mesh.ARRAY_TEX_UV] = b["uv"]
	arrays[Mesh.ARRAY_INDEX] = b["idx"]
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	am.surface_set_material(am.get_surface_count() - 1, mat)
