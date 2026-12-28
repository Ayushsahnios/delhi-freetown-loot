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


## Selected + clipped + scaled street set in map coordinates: [{"name",
## "cls", "pts": Array[Vector2]}] — or {} when the extract is missing.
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
	return {"ways": ways, "scale": s, "mid": mid, "half": half}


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
	root.add_child(gm.build_node())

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
