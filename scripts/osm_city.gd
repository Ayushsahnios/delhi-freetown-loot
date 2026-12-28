extends RefCounted
## OSM city rebuild (issue #346, phase 2 slice 1): Connaught Place on
## true proportions from the phase-1 extract — the Inner/Middle/Outer
## Circle roads at the real radii ratios (125/228/317 m in the data,
## scaled onto the map), the central park, the white colonnade bands
## between the rings, and the grid carve-out mask that hands the plaza
## over from the axis-aligned street grid to ring geometry.
## Ring centrelines are regularized to each ring's mean radius from
## the extract (the residual wobble is documented stitching-gap
## artifact — see the osm_check roundness floors); the radii ratios,
## and therefore the true proportions, carry straight through.
## Procedural buildings sit ON the new geometry: cylinder towers,
## column rings and lathe walls (de-box directive, no bare boxes).
## Ring asphalt reuses roads.gd materials; everything merges into
## two meshes (asphalt + district) under one untiered node.

const OsmStreets := preload("res://scripts/osm_streets.gd")
const Roads := preload("res://scripts/roads.gd")
const MeshTools := preload("res://scripts/meshtools.gd")

## Outer Circle centreline radius on the map: the real ~317 m ring
## scaled so the whole plaza (asphalt to ~62 m + seam allowance) fits
## inside the reserved 3x3 block core (126 m half-extent) with the
## India Gate block clear on the north.
const TARGET_OUTER_R := 56.0
## Ring road asphalt half-width — matches grid ROAD/2 so the circles
## read as the same street class, and ring traffic lanes line up with
## the grid LANE math when phase 2 slice 2 wires them in.
const RING_HW := 6.0
## Grid carve-out: mask radius grows past the ring asphalt edge so
## clipped grid spans (their quads poke inward at the corners) never
## overlap ring asphalt at the same height.
const MASK_POKE := 3.4
const WHITE := Color(0.94, 0.92, 0.85)
const PLAZA_COL := Color(0.80, 0.74, 0.62)
const LAWN := Color(0.20, 0.46, 0.22)
const TRUNK := Color(0.36, 0.26, 0.16)
const LEAF := Color(0.16, 0.38, 0.17)
const PLAZA_Y := 0.02
const PARK_Y := 0.04
const RING_Y := 0.05


## Shared ring layout, scaled to the map: {"rings": {inner/middle/
## outer: mean radius}, "scale", "center"} — or {} when the extract
## is missing or a circle failed to stitch (the osm_check CI gate
## catches both).
static func _layout() -> Dictionary:
	var districts: Array = OsmStreets.load_districts(1.0)
	if districts.is_empty():
		push_error("osm_city.gd: extract missing — CP rings not built")
		return {}
	var cp = districts[0]
	var radii := {}
	var centers := {}
	for tag in ["Inner", "Middle", "Outer"]:
		var road: Dictionary = OsmStreets.find_ring(cp, tag + " Circle")
		if road.is_empty():
			push_error("osm_city.gd: CP " + tag + " Circle missing")
			return {}
		var m: Dictionary = OsmStreets.ring_metrics(road)
		if m.is_empty():
			push_error("osm_city.gd: CP " + tag + " not ring-shaped")
			return {}
		radii[tag.to_lower()] = float(m["radius"])
		centers[tag.to_lower()] = m["center"]
	# Shared centre: mean of the three centroids (each ring's centroid
	# drifts with its own data gap; the mean is the stable centre the
	# real concentric circles share).
	var c := Vector2.ZERO
	for key in centers:
		c += centers[key]
	c /= 3.0
	var s := TARGET_OUTER_R / float(radii["outer"])
	var out := {"scale": s, "center": c, "rings": {}}
	for key in radii:
		out["rings"][key] = radii[key] * s
	return out


## Mean ring radii at map scale, for the CI gate's proportion checks.
static func ring_radii() -> Dictionary:
	var lay := _layout()
	if lay.is_empty():
		return {}
	var r: Dictionary = lay["rings"]
	return {"inner": r["inner"], "middle": r["middle"], "outer": r["outer"]}


## Grid carve-out masks for roads.gd (span clipping) and traffic.gd
## (spawn-line exclusion): one circle around the plaza.
static func grid_masks(center: Vector3) -> Array:
	var lay := _layout()
	if lay.is_empty():
		return []
	var r: float = float(lay["rings"]["outer"]) + RING_HW + MASK_POKE
	return [{"c": Vector2(center.x, center.z), "r": r}]


## The three ring circles for the minimap.
static func minimap_rings(center: Vector3) -> Array:
	var lay := _layout()
	if lay.is_empty():
		return []
	var out: Array = []
	for key in ["inner", "middle", "outer"]:
		out.append({"c": Vector2(center.x, center.z),
				"r": float(lay["rings"][key])})
	return out

## CP ring traffic lanes (issue #346 phase 2 slice 2): ring
## centrelines for traffic.gd — each circle carries two concentric
## driving lanes at ±LANE off the centreline (outer with-flow, inner
## counter-flow), mirroring the grid's lane-sign math so the follow
## gap and kerb-pull rules carry straight over.
static func ring_lanes(center: Vector3) -> Array:
	var lay := _layout()
	if lay.is_empty():
		return []
	var out: Array = []
	for key in ["inner", "middle", "outer"]:
		out.append({"c": Vector2(center.x, center.z),
				"r": float(lay["rings"][key])})
	return out


## The whole CP ring district as one untiered Node3D (roads stay
## untiered like the grid road mesh; two draw calls).
static func build_cp(center: Vector3, asphalt_mat: StandardMaterial3D) -> Node3D:
	var lay := _layout()
	var root := Node3D.new()
	root.name = "OsmCpDistrict"
	if lay.is_empty():
		return root
	var rings: Dictionary = lay["rings"]
	var c2 := Vector2(center.x, center.z)

	# --- ring roads: asphalt annuli as arc quads, u tiling along the
	# circle, v across (same texture language as the grid roads).
	var b := {"pos": PackedVector3Array(), "nrm": PackedVector3Array(),
			"uv": PackedVector2Array(), "idx": PackedInt32Array()}
	for key in ["inner", "middle", "outer"]:
		_ring_strip(b, c2, float(rings[key]))
	var am := ArrayMesh.new()
	_surface(am, b, asphalt_mat)
	var roads_mi := MeshInstance3D.new()
	roads_mi.mesh = am
	roads_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(roads_mi)

	# --- plaza, park, colonnades, towers, trees: one district mesh.
	var mt := MeshTools.new()
	var r_out := float(rings["outer"]) + RING_HW
	mt.add_lathe(PackedVector2Array(
			[Vector2(r_out + MASK_POKE - 0.3, PLAZA_Y),
			Vector2(0.0, PLAZA_Y)]), center, PLAZA_COL,
			MeshTools.FINISH_MATTE, 64)
	var park_r := float(rings["inner"]) - RING_HW - 1.0
	mt.add_lathe(PackedVector2Array(
			[Vector2(park_r, PARK_Y), Vector2(0.0, PARK_Y)]), center,
			LAWN, MeshTools.FINISH_MATTE, 48)
	_colonnade(mt, center, float(rings["inner"]) + RING_HW + 0.4,
			float(rings["middle"]) - RING_HW - 0.4, 3.4, true)
	_colonnade(mt, center, float(rings["middle"]) + RING_HW + 0.4,
			float(rings["outer"]) - RING_HW - 0.4, 3.0, false)
	_trees(mt, center, park_r)
	root.add_child(mt.build_node())
	return root


## One ring road: N arc quads between radius r-RING_HW and r+RING_HW.
static func _ring_strip(b: Dictionary, c: Vector2, r: float) -> void:
	var n := maxi(24, roundi(TAU * r / 4.0))
	var step := TAU / float(n)
	var arc := 0.0
	for i in n:
		var a0 := i * step
		var a1 := (i + 1) * step
		var p0 := c + Vector2(cos(a0), sin(a0)) * (r - RING_HW)
		var p1 := c + Vector2(cos(a0), sin(a0)) * (r + RING_HW)
		var p2 := c + Vector2(cos(a1), sin(a1)) * (r + RING_HW)
		var p3 := c + Vector2(cos(a1), sin(a1)) * (r - RING_HW)
		var chord := (r - RING_HW) * step
		_quad(b, p0, p1, p2, p3, arc, chord)
		arc += (r + RING_HW) * step
	# close the ring
	var a0 := 0.0
	var p0 := c + Vector2(1.0, 0.0) * (r - RING_HW)
	var p1 := c + Vector2(1.0, 0.0) * (r + RING_HW)
	var a1 := step
	var p2 := c + Vector2(cos(a1), sin(a1)) * (r + RING_HW)
	var p3 := c + Vector2(cos(a1), sin(a1)) * (r - RING_HW)
	_quad(b, p0, p1, p2, p3, arc, 0.0)


## One up-facing quad in the asphalt bucket (winding matches
## roads.gd _quad_up so the material lights identically).
static func _quad(b: Dictionary, p0: Vector2, p1: Vector2, p2: Vector2,
		p3: Vector2, u0: float, du: float) -> void:
	var base: int = b["pos"].size()
	var u1 := (u0 + du) / Roads.TILE_U
	var ua := u0 / Roads.TILE_U
	var pts := [p0, p1, p2, p3]
	var uvs := [Vector2(ua, 0.0), Vector2(u1, 0.0),
			Vector2(u1, 1.0), Vector2(ua, 1.0)]
	for i in 4:
		b["pos"].append(Vector3(pts[i].x, RING_Y, pts[i].y))
		b["nrm"].append(Vector3.UP)
		b["uv"].append(uvs[i])
	b["idx"].append_array(PackedInt32Array(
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


## White colonnade band between two ring roads: column ring on the
## inner edge, entablature on the column tops, shop wall behind,
## and (inner band only) the CP skyline towers piercing the wall.
static func _colonnade(mt, center: Vector3, r_lo: float, r_hi: float,
		h: float, towers: bool) -> void:
	var depth := r_hi - r_lo
	var col_r := r_lo + 1.0
	var n_col := maxi(10, roundi(TAU * col_r / 7.0))
	var col := CylinderMesh.new()
	col.top_radius = 0.5
	col.bottom_radius = 0.55
	col.height = h
	col.radial_segments = 10
	for i in n_col:
		var a := TAU * i / float(n_col)
		var pos := center + Vector3(cos(a) * col_r, h / 2.0,
				sin(a) * col_r)
		mt.add_mesh(col, Transform3D(Basis().rotated(Vector3.UP,
				-a), pos), WHITE)
	# entablature ring on the column tops
	var ent := PackedVector2Array([
			Vector2(col_r - 0.8, h), Vector2(col_r + 0.8, h),
			Vector2(col_r + 0.8, h + 0.6), Vector2(col_r - 0.8, h + 0.6)])
	mt.add_lathe(ent, center, WHITE, MeshTools.FINISH_MATTE, n_col)
	# shop wall filling the rest of the band
	var w_in := col_r + 1.3
	var w_out := minf(w_in + 2.6, r_hi - 0.2)
	if w_out > w_in:
		mt.add_lathe(PackedVector2Array([
				Vector2(w_in, 0.0), Vector2(w_in, h + 0.6),
				Vector2(w_out, h + 0.6), Vector2(w_out, 0.0)]), center,
				WHITE, MeshTools.FINISH_MATTE, 48)
	# towers: 8 white cylinders piercing the wall (CP skyline)
	if towers and depth > 4.0:
		var tw := CylinderMesh.new()
		tw.top_radius = 1.9
		tw.bottom_radius = 2.3
		tw.radial_segments = 12
		for i in 8:
			var a := TAU * i / 8.0 + TAU / 16.0
			var th := 12.0 + (i % 3) * 4.0
			tw.height = th
			var tr := (w_in + w_out) / 2.0
			var pos := center + Vector3(cos(a) * tr, th / 2.0,
					sin(a) * tr)
			mt.add_mesh(tw, Transform3D(Basis(), pos), WHITE)


## Park trees: trunk cylinder + ball canopy, deterministic ring.
static func _trees(mt, center: Vector3, park_r: float) -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.3
	trunk.bottom_radius = 0.38
	trunk.height = 2.4
	trunk.radial_segments = 8
	var crown := SphereMesh.new()
	crown.radius = 2.1
	crown.height = 4.2
	for i in 8:
		var a := TAU * i / 8.0 + 0.35
		var rr := park_r * (0.45 + 0.35 * float((i * 7) % 3) / 3.0)
		var base := center + Vector3(cos(a) * rr, 0.0, sin(a) * rr)
		mt.add_mesh(trunk, Transform3D(Basis(),
				base + Vector3(0.0, 1.2, 0.0)), TRUNK)
		mt.add_mesh(crown, Transform3D(Basis(),
				base + Vector3(0.0, 3.6, 0.0)), LEAF)
