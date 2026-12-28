extends RefCounted
## OSM Kartavya Path rebuild (issue #346, phase 3 slice 2): the
## ceremonial Rajpath axis on the real extract geometry — the full
## ~820 m Kartavya Path polyline at its true near-east-west tilt,
## scaled onto the reserved 3x1 block strip west of India Gate, with
## the true Vijay Chowk loop footprint crossing the boulevard (its
## 59x396 m extract footprint scales to a 9x59 m paved square band).
## The promenade carries the broad boulevard width (the grid ROAD
## class plus shoulders — auto-picked, veto anytime); the loop paves
## as the square's true footprint. Lawns, canal lines, avenue trees
## and the re-seated North/South Block masses (de-box directive:
## beveled sandstone) are procedural. Grid, traffic, jams and walkers
## get the carve-out mask, CP-style.
const OsmStreets := preload("res://scripts/osm_streets.gd")
const Roads := preload("res://scripts/roads.gd")
const MeshTools := preload("res://scripts/meshtools.gd")

## Map half-extent of the boulevard (region centre to axis end).
const REGION_HALF := 61.0
## Corridor half-depth: the 34 m block row plus edge trim; the chowk
## loop's arms clip to it (the true footprint stays true-proportioned,
## the tips land in the carved road zone like Chandni's window edges).
const CORRIDOR_HALF := 24.0
## Carve-out: one circle per strip block (PITCH 46 spacing) — grid
## spans clip, crossings drop, traffic never spawns, walkers gate at
## the district edge.
const MASK_R := 52.0
## Boulevards read broad: grid ROAD (12 m) + footway shoulders.
const AXIS_HW := 7.0
const STREET_Y := 0.05
const PLAZA_Y := 0.04
const GROUND_Y := 0.02
const WATER_Y := 0.035
const LAWN := Color(0.22, 0.44, 0.24)
const WATER := Color(0.30, 0.44, 0.56)
const SANDSTONE := Color(0.78, 0.64, 0.44)
const SANDSTONE_D := Color(0.68, 0.53, 0.36)
const CREAM := Color(0.92, 0.88, 0.78)
const TRUNK := Color(0.36, 0.26, 0.16)
const LEAF := Color(0.15, 0.36, 0.16)


## The axis + chowk footprint in strip-relative map coordinates, or {}
## when the extract is missing.
static func _layout() -> Dictionary:
	var districts: Array = OsmStreets.load_districts(1.0)
	if districts.is_empty():
		push_error("osm_rajpath.gd: extract missing — axis not built")
		return {}
	var raj = null
	for dist in districts:
		if String(dist.name) == "rajpath":
			raj = dist
	if raj == null:
		push_error("osm_rajpath.gd: rajpath district missing")
		return {}
	var axis: Dictionary = OsmStreets.find_named(raj, "Kartavya Path")
	var chowk: Dictionary = OsmStreets.find_ring(raj, "Vijay Chowk")
	if axis.is_empty() or chowk.is_empty():
		push_error("osm_rajpath.gd: Kartavya Path or Vijay Chowk missing")
		return {}
	var raw_axis: Array[Vector2] = axis["pts"]
	var total := _poly_len(raw_axis)
	if total < 100.0:
		push_error("osm_rajpath.gd: axis too short to rebuild")
		return {}
	# The full arc maps onto the strip: region half each side of the
	# arc midpoint — the west end seats the chowk, the east end meets
	# the India Gate forecourt.
	var s := (REGION_HALF * 2.0) / total
	var mid := _arc_mid(raw_axis)
	var apts: Array[Vector2] = []
	for p in raw_axis:
		apts.append(Vector2((p.x - mid.x) * s, (p.y - mid.y) * s))
	var raw_chowk: Array[Vector2] = chowk["pts"]
	var cpts: Array[Vector2] = []
	for p in raw_chowk:
		cpts.append(Vector2((p.x - mid.x) * s, (p.y - mid.y) * s))
	var clipped: Array[Vector2] = _clip_half_plane(cpts, CORRIDOR_HALF, 1.0)
	clipped = _clip_half_plane(clipped, -CORRIDOR_HALF, -1.0)
	if clipped.size() < 3:
		push_error("osm_rajpath.gd: chowk footprint clipped away")
		return {}
	return {"axis": apts, "chowk": clipped, "scale": s, "mid": mid}


## Grid carve-out masks for roads.gd / traffic.gd / pedestrians.gd:
## one circle per strip block.
static func grid_masks(center: Vector3) -> Array:
	var c := Vector2(center.x, center.z)
	return [{"c": c + Vector2(-46.0, 0.0), "r": MASK_R},
			{"c": c, "r": MASK_R},
			{"c": c + Vector2(46.0, 0.0), "r": MASK_R}]


## Kartavya Path lines for the minimap (issue #346 phase 3): the
## boulevard axis plus the Vijay Chowk square outline, world coords.
static func minimap_polylines(center: Vector3) -> Array:
	var lay := _layout()
	if lay.is_empty():
		return []
	var c2 := Vector2(center.x, center.z)
	var out: Array = []
	for key in ["axis", "chowk"]:
		var world: Array[Vector2] = []
		for p: Vector2 in lay[key]:
			world.append(c2 + p)
		out.append({"pts": world, "w": AXIS_HW * 2.0 if key == "axis" else 4.0})
	return out


## The ceremonial axis: lawn floor, boulevard asphalt on the true
## polyline, the chowk square footprint, canal lines, avenue trees
## and the re-seated block masses — one untiered Node3D.
static func build_rajpath(center: Vector3, asphalt_mat: StandardMaterial3D) -> Node3D:
	var root := Node3D.new()
	root.name = "OsmRajpathDistrict"
	var lay := _layout()
	if lay.is_empty():
		return root
	var c2 := Vector2(center.x, center.z)
	var axis: Array[Vector2] = lay["axis"]
	var chowk: Array[Vector2] = lay["chowk"]

	# --- lawn floor: the strip base quad (the Rajpath lawns), with
	# the boulevard, square and canals layered on top.
	var gb := {"pos": PackedVector3Array(), "nrm": PackedVector3Array(),
			"uv": PackedVector2Array(), "idx": PackedInt32Array()}
	_ground(gb, c2)
	var b := {"pos": PackedVector3Array(), "nrm": PackedVector3Array(),
			"uv": PackedVector2Array(), "idx": PackedInt32Array()}
	var acc := 0.0
	for i in range(axis.size() - 1):
		var p0: Vector2 = axis[i]
		var p1: Vector2 = axis[i + 1]
		var d := (p1 - p0)
		if d.length() < 0.05:
			continue
		var n := Vector2(-d.y, d.x).normalized() * AXIS_HW
		var a := c2 + p0
		var bb := c2 + p1
		_quad(b, a + n, a - n, bb - n, bb + n, acc, acc + d.length())
		acc += d.length()

	# --- the chowk square: the loop's true footprint, paved cream
	# (triangulated; bounding-quad fallback if the loop degenerates).
	var pb := {"pos": PackedVector3Array(), "nrm": PackedVector3Array(),
			"uv": PackedVector2Array(), "idx": PackedInt32Array()}
	_poly_surface(pb, c2, chowk)
	# --- canal lines: the promenade water channels flanking the axis,
	# split around the chowk band (they stop at the square, real-map).
	var chowk_cx := _bbox_centre(chowk).x
	for zside in [-10.5, 10.5]:
		for span in [[-54.0, chowk_cx - 11.0], [chowk_cx + 11.0, 44.0]]:
			if span[1] - span[0] > 6.0:
				_strip(pb, c2 + Vector2(float(span[0]), float(zside)),
						c2 + Vector2(float(span[1]), float(zside)), 0.7)

	# --- avenue trees + the re-seated block masses (beveled sandstone,
	# de-box directive), one district mesh.
	var mt := MeshTools.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 202612282
	_trees(mt, center, chowk_cx)
	for corner in [[-9.0, -12.5, 0], [9.0, -12.5, 1],
			[-9.0, 12.5, 1], [9.0, 12.5, 0]]:
		var cx: float = chowk_cx + float(corner[0])
		var cz: float = float(corner[1])
		var h := 11.0 + 3.0 * float(corner[2])
		var col: Color = SANDSTONE if corner[2] == 0 else SANDSTONE_D
		mt.add_bev_box(Vector3(6.5, h, 4.5),
				Vector3(center.x + cx, h / 2.0, center.z + cz), 0.6, col)
		if corner[2] == 0:
			mt.add_bev_box(Vector3(4.0, 2.0, 3.0),
					Vector3(center.x + cx, h + 1.0, center.z + cz), 0.4,
					SANDSTONE_D)
	root.add_child(mt.build_node())

	var am := ArrayMesh.new()
	_surface(am, gb, MeshTools.shared_material(LAWN))
	_surface(am, pb, MeshTools.shared_material(CREAM))
	_surface(am, b, asphalt_mat)
	var roads_mi := MeshInstance3D.new()
	roads_mi.mesh = am
	roads_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(roads_mi)
	return root


## Shoelace area (degeneracy check for the chowk footprint).
static func _area(pts: Array[Vector2]) -> float:
	var a := 0.0
	for i in pts.size():
		var p: Vector2 = pts[i]
		var q: Vector2 = pts[(i + 1) % pts.size()]
		a += p.x * q.y - q.x * p.y
	return absf(a) / 2.0


static func _bbox_centre(pts: Array[Vector2]) -> Vector2:
	var min_p := Vector2(INF, INF)
	var max_p := Vector2(-INF, -INF)
	for p: Vector2 in pts:
		min_p = min_p.min(p)
		max_p = max_p.max(p)
	if min_p.x == INF:
		return Vector2.ZERO
	return (min_p + max_p) / 2.0


static func _poly_len(pts: Array[Vector2]) -> float:
	var l := 0.0
	for i in range(pts.size() - 1):
		l += pts[i].distance_to(pts[i + 1])
	return l


## Arc-length midpoint of a polyline.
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


## Sutherland-Hodgman clip of a closed polygon against one half-plane
## (sign +1 keeps y <= limit; sign -1 keeps y >= limit).
static func _clip_half_plane(poly: Array[Vector2], limit: float,
		sign: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var n := poly.size()
	if n < 3:
		return out
	for i in n:
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		var da := sign * (a.y - limit)
		var db := sign * (b.y - limit)
		if da <= 0.0:
			out.append(a)
			if db > 0.0:
				out.append(a + (b - a) * (da / (da - db)))
		elif db <= 0.0:
			out.append(a + (b - a) * (da / (da - db)))
	return out


## Lawn floor: one up-facing quad over the strip.
static func _ground(gb: Dictionary, c2: Vector2) -> void:
	var e := REGION_HALF + 2.0
	var ez := 16.0
	var base: int = gb["pos"].size()
	var pts := [Vector2(-e, -ez), Vector2(e, -ez), Vector2(e, ez),
			Vector2(-e, ez)]
	for i in 4:
		gb["pos"].append(Vector3(c2.x + pts[i].x, GROUND_Y,
				c2.y + pts[i].y))
		gb["nrm"].append(Vector3.UP)
		gb["uv"].append(pts[i] / 8.0)
	gb["idx"].append_array(PackedInt32Array(
			[base, base + 2, base + 1, base, base + 3, base + 2]))


## The chowk footprint as a paved surface: triangulated when the
## polygon is healthy, bounding quad otherwise.
static func _poly_surface(pb: Dictionary, c2: Vector2,
		poly: Array[Vector2]) -> void:
	var packed := PackedVector2Array()
	for p: Vector2 in poly:
		packed.append(c2 + p)
	var tris: PackedInt32Array = Geometry2D.triangulate_polygon(packed)
	if tris.is_empty() or _area(poly) < 4.0:
		var c := _bbox_centre(poly)
		var min_p := Vector2(INF, INF)
		var max_p := Vector2(-INF, -INF)
		for p: Vector2 in poly:
			min_p = min_p.min(p)
			max_p = max_p.max(p)
		var half := (max_p - min_p) / 2.0
		if half.x < 1.0 or half.y < 1.0:
			return
		var base: int = pb["pos"].size()
		var pts := [c + Vector2(-half.x, -half.y), c + Vector2(
				half.x, -half.y), c + Vector2(half.x, half.y),
				c + Vector2(-half.x, half.y)]
		for i in 4:
			pb["pos"].append(Vector3(pts[i].x, PLAZA_Y, pts[i].y))
			pb["nrm"].append(Vector3.UP)
			pb["uv"].append(pts[i] / 8.0)
		pb["idx"].append_array(PackedInt32Array(
				[base, base + 2, base + 1, base, base + 3, base + 2]))
		return
	var base2: int = pb["pos"].size()
	for p: Vector2 in packed:
		pb["pos"].append(Vector3(p.x, PLAZA_Y, p.y))
		pb["nrm"].append(Vector3.UP)
		pb["uv"].append(p / 8.0)
	for t in tris:
		pb["idx"].append(base2 + t)


## One up-facing strip quad (canal lines) in the plaza bucket.
static func _strip(pb: Dictionary, a: Vector2, b2: Vector2,
		hw: float) -> void:
	var d := (b2 - a).normalized()
	var n := Vector2(-d.y, d.x) * hw
	var base: int = pb["pos"].size()
	var pts := [a + n, a - n, b2 - n, b2 + n]
	for i in 4:
		pb["pos"].append(Vector3(pts[i].x, WATER_Y, pts[i].y))
		pb["nrm"].append(Vector3.UP)
		pb["uv"].append(pts[i] / 4.0)
	pb["idx"].append_array(PackedInt32Array(
			[base, base + 2, base + 1, base, base + 3, base + 2]))


## One up-facing quad in the asphalt bucket (winding matches
## roads.gd / osm_city.gd / osm_chandni.gd so the material lights
## identically).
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


## Avenue trees: two rows flanking the promenade, skipping the chowk
## band and the gate forecourt — trunk cylinder + ball canopy
## (same vocabulary as the CP park trees).
static func _trees(mt, center: Vector3, chowk_cx: float) -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.3
	trunk.bottom_radius = 0.38
	trunk.height = 2.6
	trunk.radial_segments = 8
	var crown := SphereMesh.new()
	crown.radius = 2.0
	crown.height = 4.0
	for zside in [-9.5, 9.5]:
		var x := -54.0
		while x <= 44.0:
			if absf(x - chowk_cx) > 10.0:
				var base := Vector3(center.x + x, 0.0,
						center.z + float(zside))
				mt.add_mesh(trunk, Transform3D(Basis(),
						base + Vector3(0.0, 1.3, 0.0)), TRUNK)
				mt.add_mesh(crown, Transform3D(Basis(),
						base + Vector3(0.0, 3.8, 0.0)), LEAF)
			x += 12.0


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
