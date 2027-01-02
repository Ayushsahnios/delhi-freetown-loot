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
## Gali life B (issue #419) slice 2: kerbside lanes for the cycle /
## e-rickshaw crawl — the wide bazaar streets only, hugging the kerb
## between the stall rows and the mid-roadway shopper lanes.
const RICK_LANE_OFF := {"tertiary": 3.4, "unclassified": 2.1}
## Overhead wire tangles (issue #419): poles in the along-street gaps
## between stall seats, three sagging runs between same-side poles,
## cross-street tangles every third station.
const POLE_STEP := 15.0
const POLE_H := 5.4
const WIRE_DIP := 0.28
## Night & neon (issue #435, sprint #430 slice 3): the bazaar lights
## with the dusk curve — warm counter spill + tube accents on every
## stall front, lamp pools under every LAMP_EVERY-th wire-pole arm.
## Emissive materials + real OmniLights, driven by main.gd
## _update_day through set_night; counts print in the read-back.
const NIGHT_SPILL := Color(1.0, 0.74, 0.40)
const NIGHT_TUBES := [Color(0.98, 0.16, 0.14), Color(0.16, 0.90, 0.28),
		Color(1.00, 0.68, 0.16), Color(0.20, 0.55, 1.00)]
const NIGHT_SPILL_E := 1.6
const NIGHT_TUBE_E := 2.3
const LAMP_EVERY := 3
const LAMP_POOL_E := 2.1
const LAMP_RANGE := 15.0
const LAMP_COL := Color(1.0, 0.74, 0.42)
## Signage language mix (issue #437, sprint #430 slice 4): painted name
## boards on the stall fronts — bilingual Hindi + English is the street
## norm, single-language and Gurmukhi (Punjabi) boards the visible
## minority, per the reference board's gate 4. Counts print in the
## district read-back. Original generic trade vocabulary only — no
## real names or marks. Devanagari + Gurmukhi render through the
## bundled Noto fonts (SIL OFL, assets/fonts); English through the
## default UI font.
const HINDI := preload("res://assets/fonts/NotoSansDevanagari-Bold.ttf")
const GURMUKHI := preload(
		"res://assets/fonts/NotoSansGurmukhi-Regular.ttf")
const SIGN_MODES := ["hi_en", "hi_en", "hi", "en", "hi_en", "pa",
		"hi", "en", "hi_en", "pa", "en", "hi", "hi_en"]
const SIGN_BGS := [Color(0.10, 0.16, 0.38), Color(0.10, 0.35, 0.18),
		Color(0.45, 0.12, 0.10), Color(0.93, 0.89, 0.78)]
const SIGN_INK_DARK := Color(0.12, 0.10, 0.08)
const SIGN_INK_LIGHT := Color(0.97, 0.96, 0.90)
const SIGN_WORDS := [
	[{"hi": "सब्ज़ी", "en": "VEGETABLES", "pa": "ਸਬਜ਼ੀ"},
			{"hi": "फल", "en": "FRUIT", "pa": "ਫਲ"}],
	[{"hi": "कपड़ा", "en": "CLOTH", "pa": "ਕੱਪੜੇ"}],
	[{"hi": "मसाला", "en": "SPICES", "pa": "ਮਸਾਲੇ"}],
	[{"hi": "चाय", "en": "CHAI", "pa": "ਚਾਹ"},
			{"hi": "मिठाई", "en": "SWEETS", "pa": "ਮਠਿਆਈ"}],
]


## Selected + clipped + scaled street set in map coordinates: [{"name",
## "cls", "pts": Array[Vector2]}] — or {} when the extract is missing.
static var _lay_cache := {}

## Night dressing state (issue #435): one entry per emissive batch /
## lamp pool, cleared and refilled by each build_chandni call.
static var _night_mats: Array[StandardMaterial3D] = []
static var _night_energies: Array[float] = []
static var _night_lights: Array[OmniLight3D] = []


static func set_night(glow: float) -> void:
	## Dusk-curve driver: 0 at noon, 1 deep night — called per frame
	## by main.gd _update_day, same curve as the windows and lamps.
	for i in _night_mats.size():
		_night_mats[i].emission_energy_multiplier = \
				_night_energies[i] * glow
	for l in _night_lights:
		l.light_energy = LAMP_POOL_E * glow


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
		# Slice-2 fix (issue #419): the seat offset is the street's
		# half-width PLUS the counter half-depth — the docstring's own
		# rule. Slice 1 dropped the hw term, so counters floated
		# mid-roadway on the wide streets instead of lining the kerb.
		var half := hw + depth / 2.0 + 0.25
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


## Market clutter placement (issue #439): would a ground piece with
## half extents (ht along u, hf along v) at world pos clear every
## stall counter box? Same-frame SAT on both local axes — used at
## placement time so colliding pieces are skipped, and re-run by the
## sweep after building (sweep_bad must stay 0).
static func _clutter_clear(boxes: Array, pos: Vector3,
		u: Vector3, v: Vector3, ht: float, hf: float) -> bool:
	for sb: Dictionary in boxes:
		var t3b: Vector3 = sb["t3"]
		var f3b: Vector3 = sb["f3"]
		var hd: float = sb["hd"]
		var rel: Vector3 = pos - sb["pos"]
		var et: float = absf(u.dot(t3b)) * ht \
				+ absf(v.dot(t3b)) * hf
		var ef: float = absf(u.dot(f3b)) * ht \
				+ absf(v.dot(f3b)) * hf
		if absf(rel.dot(t3b)) < 1.3 + et \
				and absf(rel.dot(f3b)) < hd + ef:
				return false
	return true


## Furniture placement fallback (issue #455, sprint #430 slice 13):
## the fixed kerb offsets starved the furniture layer the same
## way the food layer was starved in slice 10 (shelters=1,
## skipped=5 — most shelter candidates died on colliders). One
## candidate, one ladder: the caller’s base offset on the
## caller’s side, then step the offset out, try the other kerb,
## nudge along the block. The legality checks are NEVER loosened
## — every attempt must clear the stall-box SAT and every wire
## pole exactly as slice 9 did, and the post-build sweep
## re-verifies every placed piece. Returns {"p": world position,
## "n": outward kerb normal, "a": attempt index} of the first
## clear attempt, or {} when nothing clears (the candidate is
## then skipped and counted, as before).
static func _furn_spot(boxes: Array, poles: Array, c2: Vector2,
		at: Vector2, tan: Vector2, hw: float, base_off: float,
		s: float, u: Vector3, v: Vector3, ht: float,
		hf: float) -> Dictionary:
	var tries: Array = [
			{"o": 0.0, "s": s, "d": 0.0},
			{"o": 0.55, "s": s, "d": 0.0},
			{"o": 0.0, "s": -s, "d": 0.0},
			{"o": 0.55, "s": -s, "d": 0.0},
			{"o": 0.0, "s": s, "d": 2.2},
			{"o": 0.0, "s": s, "d": -2.2},
			{"o": 0.0, "s": -s, "d": 2.2},
			{"o": 0.0, "s": -s, "d": -2.2},
			{"o": 0.9, "s": s, "d": 0.0}]
	var att := 0
	for tr: Dictionary in tries:
		var n := Vector2(-tan.y, tan.x) * float(tr["s"])
		var off: float = hw + base_off + float(tr["o"])
		var atb: Vector2 = at + tan * float(tr["d"])
		var cand := Vector3(c2.x + atb.x + n.x * off, 0.0,
				c2.y + atb.y + n.y * off)
		if _furn_clear(boxes, poles, cand, u, v, ht, hf):
			return {"p": cand, "n": Vector3(n.x, 0.0, n.y),
					"a": att}
		att += 1
	return {}

## Street furniture clearance (issue #447): the same stall-box
## SAT shape as _clutter_clear plus a pole-point radius check —
## a shelter/bin/box is placed only when it clears every counter
## and every wire pole; the post-build sweep re-runs both checks.
static func _furn_clear(boxes: Array, poles: Array, pos: Vector3,
		u: Vector3, v: Vector3, ht: float, hf: float) -> bool:
	for sb: Dictionary in boxes:
		var t3b: Vector3 = sb["t3"]
		var f3b: Vector3 = sb["f3"]
		var hd: float = sb["hd"]
		var rel: Vector3 = pos - sb["pos"]
		var et: float = absf(u.dot(t3b)) * ht \
				+ absf(v.dot(t3b)) * hf
		var ef: float = absf(u.dot(f3b)) * ht \
				+ absf(v.dot(f3b)) * hf
		if absf(rel.dot(t3b)) < 1.3 + et \
				and absf(rel.dot(f3b)) < hd + ef:
				return false
	for pp: Vector2 in poles:
		var relp := Vector3(pp.x - pos.x, 0.0, pp.y - pos.z)
		if absf(relp.dot(u)) < ht + 0.14 \
				and absf(relp.dot(v)) < hf + 0.14:
				return false
	return true


## One seat attempt on one side of a gali (issue #418): dropped whole
## when the seat lands on any other gali's strip — junction mouths
## stay clear so no counter blocks a crossing lane.
static func _seat_side(ways: Array, wi: int, at: Vector2,
	tangent: Vector2, side: float, half: float, depth: float,
	c2: Vector2, out: Array) -> void:
	var fwd := Vector2(-tangent.y, tangent.x) * side
	var pos2 := at + fwd * half
	# Own-way bend check (issue #419, CI osm gate): the offset is
	# perpendicular to THIS segment, but where the street curves the
	# polyline's other segments swing toward the seat and it lands
	# back inside the roadway (the real Chandni Chowk centreline has
	# a gentle S-bend). The seat's own segment never trips this: its
	# distance is half, which exceeds hw + 0.1 by construction, so a
	# full own-polyline sweep at the gate tolerance drops only true
	# bend cases — the seat simply does not fit there, skip it.
	var own_hw: float = WIDTHS.get(
		String(ways[wi]["cls"]), 3.0) / 2.0
	if _near_poly(pos2, ways[wi]["pts"], own_hw + 0.1):
		return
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
		# Slice-2 (issue #419): the vendor stands at the counter's
		# street-side end — clear of the counter box — hawking across
		# the gali, not inside the stall geometry.
		var end := Vector2(fwd.y, -fwd.x) * 1.75
		var p: Vector3 = a["pos"] + Vector3(end.x, 0.0, end.y) \
				- Vector3(fwd.x, 0.0, fwd.y) * 0.55
		out.append({"pos": p, "face": Vector3(fwd.x, 0.0, fwd.y)})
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


## Gali life B (issue #419) slice 2: kerbside lanes for the cycle /
## e-rickshaw crawl — one per side of the wide bazaar streets only
## (the narrow galis stay walking lanes), offset to hug the kerb
## clear of the stall rows. World-space polylines with per-vertex
## cumulative arc lengths, the same shape the walker lanes carry.
static func traffic_lanes(center: Vector3) -> Array:
	var lay := _layout()
	if lay.is_empty():
		return []
	var c2 := Vector2(center.x, center.z)
	var out: Array = []
	for w: Dictionary in lay["ways"]:
		var cls := String(w["cls"])
		if not RICK_LANE_OFF.has(cls):
			continue
		var off: float = RICK_LANE_OFF[cls]
		var pts: Array[Vector2] = w["pts"]
		if pts.size() < 2:
			continue
		for side in [1.0, -1.0]:
			var lane_pts: Array[Vector3] = []
			var cum: Array = []
			var acc := 0.0
			for i in pts.size():
				# averaged adjacent-segment normal, like the walker
				# lanes: curved galis get smooth kerbside lanes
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
			if lane_pts.size() >= 2 and acc > 25.0:
				# side/off carry the file's side of the way and its
				# centerline offset — the weave bounds (issue #459)
				# derive from them.
				out.append({"pts": lane_pts, "cum": cum, "len": acc,
						"side": side, "off": off})
	return out


## The old-city district: market ground, true-proportion gali strips
## and procedural market blocks — one untiered Node3D (two meshes).
static func build_chandni(center: Vector3, asphalt_mat: StandardMaterial3D) -> Node3D:
	var root := Node3D.new()
	root.name = "OsmChandniDistrict"
	_night_mats.clear()
	_night_energies.clear()
	_night_lights.clear()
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
	# wide bazaar streets (for the slice-2 painted boards): the
	# block faces that front these get the vernacular sign boards
	var wide: Array = []
	for w: Dictionary in ways:
		var clsw := String(w["cls"])
		if clsw == "tertiary" or clsw == "unclassified":
			wide.append({"pts": w["pts"],
				"hw": WIDTHS.get(clsw, 3.0) / 2.0})
	var boards := 0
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
				# Gali life B (issue #419) slice 2: painted trade boards on
				# the block faces that front the wide bazaar streets —
				# deep painted fields with a trim border and a trade
				# pictogram (diya, scissors, cloth bolts, sweets, lotus):
				# the vernacular board vocabulary, no real names.
				if h >= 7.0 and rng.randf() < 0.5 and boards < 22 \
						and not wide.is_empty():
					var bp2 := Vector2(px, pz)
					var best_d := 1.0e9
					var bn := Vector2.ZERO
					var bhw := 0.0
					for ww in wide:
						var wpts5: Array[Vector2] = ww["pts"]
						for i5 in range(wpts5.size() - 1):
							var s05 := wpts5[i5]
							var s15 := wpts5[i5 + 1]
							var sd5 := s15 - s05
							var l25 := sd5.length_squared()
							var tt5 := 0.0
							if l25 > 0.0001:
								tt5 = clampf((bp2 - s05).dot(sd5) / l25,
										0.0, 1.0)
							var cl5 := s05 + sd5 * tt5
							var dd5 := bp2.distance_to(cl5)
							if dd5 < best_d:
								best_d = dd5
								bn = (cl5 - bp2) / maxf(dd5, 0.001)
								bhw = float(ww["hw"])
					if best_d < bhw + 3.2 + fs * 0.71 + 2.2:
						var dir5 := Vector3(bn.x, 0.0, bn.y)
						var sup := fs * (absf(dir5.x) + absf(dir5.z)) / 2.0
						var by := minf(h - 1.0, 4.7)
						var bpos := Vector3(center.x + px, by,
								center.z + pz) + dir5 * (sup + 0.06)
						var yaw5 := atan2(dir5.x, dir5.z)
						var fields := [Color(0.10, 0.16, 0.38),
								Color(0.10, 0.30, 0.16),
								Color(0.42, 0.10, 0.12),
								Color(0.90, 0.86, 0.72)]
						var bc: Color = fields[rng.randi() % fields.size()]
						var trimc := Color(0.92, 0.88, 0.76) \
								if bc.r < 0.5 else Color(0.15, 0.12, 0.08)
						gm.add_bev_box(Vector3(2.1, 0.85, 0.09),
								bpos, 0.02, bc, yaw5)
						for edge in [-0.35, 0.35]:
							gm.add_bev_box(Vector3(2.1, 0.09, 0.12),
									bpos + Vector3(0.0, edge, 0.0),
									0.02, trimc, yaw5)
						_board_pictogram(gm, rng, bpos, yaw5)
						boards += 1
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
	# Market clutter & placement sweep (issue #439, sprint #430
	# slice 5): ground-level goods at the stall ends + the sweep
	# records — crate towers on one end, ground spice sacks on the
	# other, checked after building (see the sweep below the loops).
	var clutters: Array = []
	var stall_boxes: Array = []
	var pole_pts: Array = []
	var clut_crates := 0
	var clut_sacks := 0
	var clut_skipped := 0
	# Night & neon (issue #435): emissive batches live outside the
	# merged district mesh — spill/tube/head boxes get their own
	# per-material meshes so they can glow after dark.
	var night_spill := MeshTools.new()
	var night_tubes: Array[MeshTools] = []
	for i in NIGHT_TUBES.size():
		night_tubes.append(MeshTools.new())
	var night_strip := BoxMesh.new()
	night_strip.size = Vector3(2.6, 0.18, 0.06)
	var night_tube := BoxMesh.new()
	night_tube.size = Vector3(1.9, 0.06, 0.06)
	var lamp_head := BoxMesh.new()
	lamp_head.size = Vector3(0.26, 0.10, 0.26)
	var nightlit := 0
	var sign_hi_en := 0
	var sign_hi := 0
	var sign_en := 0
	var sign_pa := 0
	# Stall counter boxes pre-collected from every anchor so clutter
	# placement can be checked against ALL seats (not just the ones
	# built so far) before a piece is added to the mesh.
	for a0: Dictionary in anchors:
		var fwd0: Vector2 = a0["fwd"]
		stall_boxes.append({"pos": a0["pos"],
				"t3": Vector3(fwd0.y, 0.0, -fwd0.x),
				"f3": Vector3(fwd0.x, 0.0, fwd0.y),
				"hd": a0["depth"] / 2.0})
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
		# Night & neon (issue #435): warm spill along the street face
		# of the counter + a tube accent under the awning edge — the
		# stall reads as a lit shopfront after dark.
		night_spill.add_mesh(night_strip, Transform3D(
					Basis(Vector3.UP, yaw),
				pos - f3 * (depth / 2.0 + 0.03)
						+ Vector3(0.0, 1.35, 0.0)), Color.WHITE)
		night_tubes[ai % NIGHT_TUBES.size()].add_mesh(night_tube,
				Transform3D(Basis(Vector3.UP, yaw),
				pos - f3 * (depth / 2.0 - 0.35)
						+ Vector3(0.0, 2.38, 0.0)), Color.WHITE)
		nightlit += 1
		# Signage language mix (issue #437, sprint #430 slice 4):
		# painted name board flush under the awning, on the street
		# face — language rolled per anchor index (deterministic mix),
		# the slice-3 tube just above it lights it after dark.
		var styp := ai % 4
		var smode: String = SIGN_MODES[ai % SIGN_MODES.size()]
		var varnt := (ai / SIGN_MODES.size()) % 2
		var swords: Dictionary = SIGN_WORDS[styp][
				varnt % SIGN_WORDS[styp].size()]
		var sbg: Color = SIGN_BGS[ai % SIGN_BGS.size()]
		var sink: Color = SIGN_INK_LIGHT if sbg.r < 0.5 \
				else SIGN_INK_DARK
		var n3 := -f3
		var syaw := atan2(n3.x, n3.z)
		var sbpos := pos - f3 * (depth / 2.0 - 0.12) \
				+ Vector3(0.0, 2.12, 0.0)
		gm.add_bev_box(Vector3(2.0, 0.42, 0.05), sbpos, 0.02,
				sbg, syaw)
		_stall_text(root, swords, smode, sbpos + n3 * 0.05, syaw,
				sink)
		match smode:
			"hi_en":
				sign_hi_en += 1
			"hi":
				sign_hi += 1
			"en":
				sign_en += 1
			_:
				sign_pa += 1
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
		# Market clutter (issue #439, sprint #430 slice 5): ground
		# goods at the stall ends — a stacked crate tower on one end,
		# a ground spice sack on the other, at eye height from the
		# lane so the rows read as a market street, not bare counters.
		# Offsets sit past the counter half-width (1.3 m) with margin;
		# every piece is checked against ALL seat boxes at placement
		# time (curved rows and junction mouths pinch some gaps) —
		# colliding pieces are skipped and counted, and the sweep
		# below re-verifies everything that was built.
		var e5: float = 1.0 if ai % 2 == 0 else -1.0
		var cp5 := pos + t3 * (1.85 * e5) \
				- f3 * (depth / 2.0 - 0.40)
		var sp5 := pos + t3 * (1.75 * -e5) \
				- f3 * (depth / 2.0 - 0.34)
		if _clutter_clear(stall_boxes, cp5, t3, f3, 0.37, 0.28):
			gm.add_bev_box(Vector3(0.74, 0.34, 0.56),
					Vector3(cp5.x, 0.17, cp5.z), 0.05,
					woods[(ai + 1) % 3], yaw)
			gm.add_bev_box(Vector3(0.58, 0.16, 0.44),
					Vector3(cp5.x, 0.42, cp5.z), 0.03,
					produce_cols[(ai + 2) % 4], yaw)
			gm.add_bev_box(Vector3(0.50, 0.26, 0.40),
					Vector3(cp5.x, 0.63, cp5.z), 0.04,
					woods[(ai + 2) % 3], yaw)
			clutters.append({"c": Vector3(cp5.x, 0.0, cp5.z),
					"u": t3, "v": f3, "ht": 0.37, "hf": 0.28,
					"y0": 0.17 - 0.34 / 2.0})
			clut_crates += 1
		else:
			clut_skipped += 1
		if _clutter_clear(stall_boxes, sp5, t3, f3, 0.35, 0.35):
			var gsack := SphereMesh.new()
			gsack.radius = 0.5
			gsack.height = 1.0
			gsack.radial_segments = 6
			gsack.rings = 4
			gm.add_mesh(gsack, Transform3D(Basis().scaled(
					Vector3(0.70, 0.50, 0.70)),
					Vector3(sp5.x, 0.25, sp5.z)),
					spice_cols[ai % 3])
			clutters.append({"c": Vector3(sp5.x, 0.0, sp5.z),
					"u": t3, "v": f3, "ht": 0.35, "hf": 0.35,
					"y0": 0.25 - 0.5 * 0.50})
			clut_sacks += 1
		else:
			clut_skipped += 1
	# --- Gali life B (issue #419) slice 2: overhead wire tangles.
	# Poles stand in the along-street gaps midway between stall seats
	# (at the counter depth line, so nothing overlaps); on the narrow
	# walking galis they sit just past the kerb. Same-side poles carry
	# three sagging runs; every third station ties the two sides of
	# the gali together with a four-wire cross tangle.
	var poles := 0
	var wires := 0
	var wire_col := Color(0.05, 0.05, 0.06)
	var wpole_col := Color(0.40, 0.34, 0.28)
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.07
	pole_mesh.bottom_radius = 0.10
	pole_mesh.height = POLE_H
	pole_mesh.radial_segments = 6
	var arm_mesh := BoxMesh.new()
	arm_mesh.size = Vector3(0.92, 0.07, 0.07)
	for w: Dictionary in ways:
		var cls5 := String(w["cls"])
		var hw5: float = WIDTHS.get(cls5, 3.0) / 2.0
		var wide5 := cls5 == "tertiary" or cls5 == "unclassified"
		var depth5 := 4.2 if cls5 == "tertiary" else \
				(3.0 if wide5 else 0.0)
		var pole_off: float = hw5 + 0.25 + depth5 / 2.0 \
				if wide5 else hw5 + 0.55
		var pts5: Array[Vector2] = w["pts"]
		var acc5 := 0.0
		var next_pole := 7.75
		var last: Array = [null, null]
		var since_cross := 0
		for i5 in range(pts5.size() - 1):
			var p05 := pts5[i5]
			var p15 := pts5[i5 + 1]
			var seg5 := p05.distance_to(p15)
			if seg5 < 0.05:
				continue
			var tan5 := (p15 - p05) / seg5
			while acc5 + seg5 >= next_pole:
				var t5 := (next_pole - acc5) / seg5
				var at5 := p05 + (p15 - p05) * t5
				var tops: Array = []
				var lamp_here := (poles + 2) % (2 * LAMP_EVERY) == 0
				for s5 in [1.0, -1.0]:
					var nrm5: Vector2 = Vector2(-tan5.y, tan5.x) * s5
					var n35 := Vector3(nrm5.x, 0.0, nrm5.y)
					var base5 := Vector3(
							c2.x + at5.x + nrm5.x * pole_off,
							POLE_H / 2.0,
							c2.y + at5.y + nrm5.y * pole_off)
					gm.add_mesh(pole_mesh, Transform3D(Basis(),
							base5), wpole_col)
					gm.add_mesh(arm_mesh, Transform3D(
								Basis(n35, Vector3.UP,
										Vector3(-nrm5.y, 0.0, nrm5.x)),
								base5 + Vector3(0.0, POLE_H / 2.0 - 0.2,
										0.0)), wpole_col)
					var top5 := base5 + Vector3(0.0, POLE_H / 2.0, 0.0)
					tops.append(top5)
					pole_pts.append(Vector2(base5.x, base5.z))
					if s5 > 0.0 and lamp_here:
						# Night & neon (issue #435): every LAMP_EVERY-th
						# station carries a lamp pool — warm OmniLight
						# under the arm tip, glowing head box in the
						# spill batch.
						var lpos := top5 + n35 * 0.42 \
								+ Vector3(0.0, -0.45, 0.0)
						var nl := OmniLight3D.new()
						nl.position = lpos
						nl.light_color = LAMP_COL
						nl.omni_range = LAMP_RANGE
						nl.light_energy = 0.0
						root.add_child(nl)
						_night_lights.append(nl)
						night_spill.add_mesh(lamp_head,
								Transform3D(Basis(),
								lpos + Vector3(0.0, 0.17, 0.0)),
							Color.WHITE)
					var si5 := 0 if s5 > 0.0 else 1
					if last[si5] != null:
						var lp: Vector3 = last[si5]
						for k5 in 3:
							var o5 := Vector3(0.0, -0.13 * k5, 0.0) \
									+ n35 * (0.34 * (k5 - 1))
							_wire(gm, lp + o5, top5 + o5, wire_col, 0.22)
							wires += 2
					last[si5] = top5
				since_cross += 1
				if since_cross >= 3:
					since_cross = 0
					for k5 in 4:
						var j5 := Vector3(0.0, -0.1 - 0.16 * k5, 0.0)
						_wire(gm, tops[0] + j5, tops[1] + j5,
								wire_col, 0.15 + 0.09 * k5)
						wires += 2
				poles += 2
				next_pole += POLE_STEP
			acc5 += seg5
	# --- Street furniture (issue #447, sprint #430 slice 9): bus
	# queue shelters, municipal dustbins and electric junction
	# boxes at the kerb line of the wide galis. A shelter needs a
	# ~4.4 m clear window along the street, so it lands where the
	# stall rows pinch open — junction mouths and curve gaps, where
	# real bus stops sit; bins and boxes fit the between-counter
	# gaps. Every piece is SAT-checked against ALL stall boxes plus
	# pole clearance at placement time; colliders are skipped,
	# counted, and re-verified by the sweep below.
	var furn: Array = []
	var shelters := 0
	var bins := 0
	var jboxes := 0
	var furn_skipped := 0
	var furn_fb := 0
	var shelter_roof := Color(0.33, 0.36, 0.40)
	var shelter_frame := Color(0.72, 0.54, 0.24)
	var shelter_panel := Color(0.86, 0.84, 0.78)
	var bench_col := Color(0.42, 0.30, 0.18)
	var bin_col := Color(0.22, 0.30, 0.24)
	var jbox_col := Color(0.45, 0.47, 0.42)
	var spost := CylinderMesh.new()
	spost.top_radius = 0.06
	spost.bottom_radius = 0.08
	spost.height = 2.5
	spost.radial_segments = 6
	var binm := CylinderMesh.new()
	binm.top_radius = 0.34
	binm.bottom_radius = 0.27
	binm.height = 0.9
	binm.radial_segments = 8
	for w: Dictionary in ways:
		var cls6 := String(w["cls"])
		if cls6 != "tertiary" and cls6 != "unclassified":
			continue
		var hw6: float = WIDTHS.get(cls6, 3.0) / 2.0
		var pts6: Array[Vector2] = w["pts"]
		var acc6 := 0.0
		var next_f := 5.0
		var fi6 := 0
		for i6 in range(pts6.size() - 1):
			var p06 := pts6[i6]
			var p16 := pts6[i6 + 1]
			var seg6 := p06.distance_to(p16)
			if seg6 < 0.05:
				continue
			var tan6 := (p16 - p06) / seg6
			while acc6 + seg6 >= next_f:
				var t6 := (next_f - acc6) / seg6
				var at6 := p06 + (p16 - p06) * t6
				var f36 := Vector3(tan6.x, 0.0, tan6.y)
				var t36 := Vector3(tan6.y, 0.0, -tan6.x)
				var yaw6 := atan2(-tan6.x, tan6.y)
				var s6: float = 1.0 if (fi6 / 2) % 2 == 0 else -1.0
				var kind := fi6 % 7
				if kind == 0 and cls6 == "tertiary":
					# Bus queue shelter: roof slab, back panel,
					# three posts, slab bench — beveled, muted.
					# Shelter placement fallback (issue #455, slice 13):
					# the fixed kerb offset starved the shelters
					# (shelters=1, skipped=5) — _furn_spot walks the
					# same legal checks at offset-out, other-kerb and
					# along-block nudged positions; nothing is loosened,
					# the sweep re-verifies every placed piece.
					var sp6 := _furn_spot(stall_boxes, pole_pts, c2,
							at6, tan6, hw6, 1.6, s6, t36, f36,
							0.85, 2.2)
					if not sp6.is_empty():
						var c6: Vector3 = sp6["p"]
						var n36: Vector3 = sp6["n"]
						gm.add_bev_box(Vector3(1.7, 0.14, 4.4),
								c6 + Vector3(0.0, 2.42, 0.0),
								0.05, shelter_roof, yaw6)
						gm.add_bev_box(Vector3(0.10, 1.9, 4.0),
								c6 + n36 * 0.75
										+ Vector3(0.0, 1.45, 0.0),
								0.03, shelter_panel, yaw6)
						for e6 in [-1.95, 0.0, 1.95]:
							gm.add_mesh(spost, Transform3D(Basis(),
									c6 + n36 * 0.80 + f36 * e6
											+ Vector3(0.0, 1.25, 0.0)),
									shelter_frame)
						gm.add_bev_box(Vector3(0.42, 0.5, 3.4),
								c6 + n36 * 0.40
										+ Vector3(0.0, 0.25, 0.0),
								0.04, bench_col, yaw6)
						furn.append({"c": c6, "u": t36, "v": f36,
								"ht": 0.85, "hf": 2.2, "y0": 0.0})
						shelters += 1
						if int(sp6["a"]) > 0:
							furn_fb += 1
					else:
						furn_skipped += 1
				elif kind == 1 or kind == 3:
					# Municipal dustbin at the kerb.
					# Placement fallback (issue #455, slice 13): the
					# shared ladder — offset out, other kerb, nudge.
					var bp6 := _furn_spot(stall_boxes, pole_pts, c2,
							at6, tan6, hw6, 0.75, s6, t36, f36,
							0.36, 0.36)
					if not bp6.is_empty():
						var b6: Vector3 = bp6["p"] + Vector3(0.0, 0.45, 0.0)
						gm.add_mesh(binm, Transform3D(Basis(), b6),
								bin_col)
						furn.append({"c": Vector3(b6.x, 0.0, b6.z),
								"u": t36, "v": f36,
								"ht": 0.36, "hf": 0.36, "y0": 0.0})
						bins += 1
						if int(bp6["a"]) > 0:
							furn_fb += 1
					else:
						furn_skipped += 1
				elif kind == 5:
					# Electric junction box at the kerb.
					# Placement fallback (issue #455, slice 13): the
					# shared ladder — offset out, other kerb, nudge.
					var jp6 := _furn_spot(stall_boxes, pole_pts, c2,
							at6, tan6, hw6, 0.72, s6, t36, f36,
							0.21, 0.28)
					if not jp6.is_empty():
						var j6: Vector3 = jp6["p"] + Vector3(0.0, 0.43, 0.0)
						gm.add_bev_box(Vector3(0.42, 0.85, 0.55), j6,
								0.04, jbox_col, yaw6)
						furn.append({"c": Vector3(j6.x, 0.0, j6.z),
								"u": t36, "v": f36,
								"ht": 0.21, "hf": 0.28, "y0": 0.0})
						jboxes += 1
						if int(jp6["a"]) > 0:
							furn_fb += 1
					else:
						furn_skipped += 1
				fi6 += 1
				next_f += 11.0
			acc6 += seg6
	# --- Street food (issue #449, sprint #430 slice 10): fruit
	# carts, tandoor points and chai kettle stands — the food layer
	# of the Delhi element list. Placed on the #447 furniture
	# legality system (SAT vs every stall counter box + pole
	# clearance) plus a rect check against placed furniture, so the
	# food layer never stacks on shelters/bins; the sweep below
	# re-runs all three checks.
	var foods: Array = []
	var fcarts := 0
	var tandoors := 0
	var chai_ct := 0
	var food_skipped := 0
	var food_fb := 0
	var fruit_cols := [Color(0.92, 0.55, 0.10), Color(0.85, 0.75, 0.16),
			Color(0.62, 0.55, 0.14)]
	var cart_wood := Color(0.45, 0.32, 0.20)
	var clay_col := Color(0.55, 0.34, 0.22)
	var coal_col := Color(0.16, 0.13, 0.11)
	var kettle_col := Color(0.62, 0.62, 0.60)
	var froot := SphereMesh.new()
	froot.radius = 0.16
	froot.height = 0.32
	froot.radial_segments = 6
	froot.rings = 3
	var tandoor := CylinderMesh.new()
	tandoor.top_radius = 0.30
	tandoor.bottom_radius = 0.38
	tandoor.height = 0.85
	tandoor.radial_segments = 8
	var cwheel := CylinderMesh.new()
	cwheel.top_radius = 0.32
	cwheel.bottom_radius = 0.32
	cwheel.height = 0.12
	cwheel.radial_segments = 8
	var kettle := SphereMesh.new()
	kettle.radius = 0.22
	kettle.height = 0.36
	kettle.radial_segments = 6
	kettle.rings = 3
	var cupm := CylinderMesh.new()
	cupm.top_radius = 0.05
	cupm.bottom_radius = 0.035
	cupm.height = 0.09
	cupm.radial_segments = 6
	for w: Dictionary in ways:
		var cls7 := String(w["cls"])
		if cls7 != "tertiary" and cls7 != "unclassified":
			continue
		var hw7: float = WIDTHS.get(cls7, 3.0) / 2.0
		var pts7: Array[Vector2] = w["pts"]
		var acc7 := 0.0
		var next_fd := 8.0
		var fi7 := 0
		for i7 in range(pts7.size() - 1):
			var p07 := pts7[i7]
			var p17 := pts7[i7 + 1]
			var seg7 := p07.distance_to(p17)
			if seg7 < 0.05:
				continue
			var tan7 := (p17 - p07) / seg7
			while acc7 + seg7 >= next_fd:
				var t7 := (next_fd - acc7) / seg7
				var at7 := p07 + (p17 - p07) * t7
				var f37 := Vector3(tan7.x, 0.0, tan7.y)
				var t37 := Vector3(tan7.y, 0.0, -tan7.x)
				var yaw7 := atan2(-tan7.x, tan7.y)
				var s7: float = 1.0 if (fi7 / 2) % 2 == 0 else -1.0
				var kind7 := fi7 % 9
				var ht7: float = 0.75
				var hf7: float = 1.15
				if kind7 == 3:
					ht7 = 0.45
					hf7 = 0.45
				elif kind7 == 6:
					ht7 = 0.5
					hf7 = 0.7
				# Chai-stand repair (issue #453, sprint #430 slice 12):
				# the single fixed kerb offset starved the food layer in
				# slice 10 (chai=0, skipped=10 — every kind-6 candidate
				# died on a collider). Before a candidate is skipped it
				# now walks a fallback ladder: step the kerb offset out,
				# try the other kerb, nudge along the block. The legality
				# checks are NEVER loosened — every attempt must clear the
				# stall-box SAT, every wire pole and every placed furniture
				# rect exactly as before, and the post-build sweep re-runs
				# them all on whatever lands (food_bad must stay 0).
				var tries7: Array = [
					{"o": 1.35, "s": s7, "d": 0.0},
					{"o": 1.85, "s": s7, "d": 0.0},
					{"o": 1.35, "s": -s7, "d": 0.0},
					{"o": 1.85, "s": -s7, "d": 0.0},
					{"o": 1.35, "s": s7, "d": 2.2},
					{"o": 1.35, "s": s7, "d": -2.2},
					{"o": 1.35, "s": -s7, "d": 2.2},
					{"o": 1.35, "s": -s7, "d": -2.2}]
				if kind7 == 6:
					# The chai stand is the smallest food box — it also
					# gets the extended along-block nudges so at least a
					# couple always find a legal kerb spot.
					for d7 in [4.4, -4.4, 6.6, -6.6]:
						tries7.append({"o": 1.6, "s": s7, "d": d7})
				var fp7 := Vector3.ZERO
				var clear7 := false
				var att7 := 0
				for tr7: Dictionary in tries7:
					var n7 := Vector2(-tan7.y, tan7.x) * float(tr7["s"])
					var off7: float = hw7 + float(tr7["o"])
					var at7b: Vector2 = at7 + tan7 * float(tr7["d"])
					var cand7 := Vector3(c2.x + at7b.x + n7.x * off7,
							0.0, c2.y + at7b.y + n7.y * off7)
					var ok7 := _furn_clear(stall_boxes, pole_pts,
							cand7, t37, f37, ht7, hf7)
					if ok7:
						for fb: Dictionary in furn:
							var relf := Vector3(
								fb["c"].x - cand7.x, 0.0,
								fb["c"].z - cand7.z)
							if absf(relf.dot(t37)) < fb["ht"] + ht7 \
								and absf(relf.dot(f37)) < fb["hf"] + hf7:
								ok7 = false
								break
						if ok7:
							fp7 = cand7
							clear7 = true
							if att7 > 0:
								food_fb += 1
							break
					att7 += 1
				if not clear7:
					food_skipped += 1
				elif kind7 == 0 or kind7 == 4:
					# Fruit cart (rehri): flat bed on two wheels,
					# three stacked fruit mounds.
					gm.add_bev_box(Vector3(1.5, 0.14, 2.3),
							fp7 + Vector3(0.0, 0.78, 0.0),
							0.04, cart_wood, yaw7)
					for e7 in [0.82, -0.82]:
						gm.add_mesh(cwheel, Transform3D(
								Basis(f37, t37, Vector3.UP),
								fp7 + t37 * e7
										+ Vector3(0.0, 0.34, 0.0)),
								coal_col)
					for j7 in 3:
						var mcol: Color = fruit_cols[j7]
						var mc7 := fp7 + f37 * (j7 - 1) * 0.7 \
								+ Vector3(0.0, 0.95, 0.0)
						for row7 in 3:
							var rn7 := 3 - row7
							for a7 in rn7:
								var ax7 := (a7 - (rn7 - 1) / 2.0) * 0.26
								gm.add_mesh(froot, Transform3D(Basis(),
										mc7 + t37 * ax7
												+ f37 * (0.06 * row7)
												+ Vector3(0.0,
														0.13 * row7, 0.0)),
										mcol)
					foods.append({"c": fp7, "u": t37, "v": f37,
							"ht": 0.75, "hf": 1.15, "y0": 0.0})
					fcarts += 1
				elif kind7 == 3:
					# Tandoor point: clay oven with a charcoal mouth.
					gm.add_mesh(tandoor, Transform3D(Basis(),
							fp7 + Vector3(0.0, 0.43, 0.0)), clay_col)
					gm.add_mesh(tandoor, Transform3D(Basis().scaled(
							Vector3(0.42, 0.14, 0.42)),
							fp7 + Vector3(0.0, 0.92, 0.0)), coal_col)
					foods.append({"c": fp7, "u": t37, "v": f37,
							"ht": 0.45, "hf": 0.45, "y0": 0.0})
					tandoors += 1
				elif kind7 == 6:
					# Chai kettle stand: low counter, kettle,
					# three kullad cups.
					gm.add_bev_box(Vector3(0.9, 0.75, 1.3),
							fp7 + Vector3(0.0, 0.37, 0.0),
							0.04, cart_wood, yaw7)
					gm.add_mesh(kettle, Transform3D(Basis().scaled(
							Vector3(1.0, 0.75, 1.0)),
							fp7 + f37 * 0.35 + Vector3(0.0, 0.95, 0.0)),
							kettle_col)
					for c7 in 3:
						gm.add_mesh(cupm, Transform3D(Basis(),
								fp7 - f37 * (0.3 + 0.14 * c7)
										+ Vector3(0.0, 0.83, 0.0)),
								clay_col)
					foods.append({"c": fp7, "u": t37, "v": f37,
							"ht": 0.5, "hf": 0.7, "y0": 0.0})
					chai_ct += 1
				fi7 += 1
				next_fd += 17.0
			acc7 += seg7
	root.add_child(gm.build_node())
	# --- Market clutter placement sweep (issue #439, gate 4): every
	# ground piece re-checked after building — base y on the street
	# plane (y-band, no float), separation from every stall counter
	# box on both local axes (no interpenetration, own and
	# neighbouring seats), and clearance from the wire poles. Any
	# sweep_bad > 0 is a placement bug to fix, never to hide.
	var sweep_bad := 0
	var sweep_notes: Array = []
	for cb: Dictionary in clutters:
		var y0: float = cb["y0"]
		if y0 < -0.02 or y0 > 0.08:
			sweep_bad += 1
			continue
		var cc: Vector3 = cb["c"]
		var u5: Vector3 = cb["u"]
		var v5: Vector3 = cb["v"]
		var ht: float = cb["ht"]
		var hf: float = cb["hf"]
		for sb: Dictionary in stall_boxes:
			var t3b: Vector3 = sb["t3"]
			var f3b: Vector3 = sb["f3"]
			var hd: float = sb["hd"]
			var rel: Vector3 = cc - sb["pos"]
			var et: float = absf(u5.dot(t3b)) * ht \
					+ absf(v5.dot(t3b)) * hf
			var ef: float = absf(u5.dot(f3b)) * ht \
					+ absf(v5.dot(f3b)) * hf
			if absf(rel.dot(t3b)) < 1.3 + et \
					and absf(rel.dot(f3b)) < hd + ef:
				sweep_bad += 1
				sweep_notes.append("clutter@%.1f,%.1f overlaps counter" % [cc.x, cc.z])
		for pp: Vector2 in pole_pts:
			var relp := Vector3(pp.x - cc.x, 0.0, pp.y - cc.z)
			if absf(relp.dot(u5)) < ht + 0.10 \
					and absf(relp.dot(v5)) < hf + 0.10:
				sweep_bad += 1
				sweep_notes.append("clutter@%.1f,%.1f hits pole %.1f,%.1f" % [cc.x, cc.z, pp.x, pp.y])
	# Night & neon (issue #435): attach the emissive batches and print
	# the night counts with the district read-back line.
	_night_attach(root, night_spill, NIGHT_SPILL, NIGHT_SPILL_E)
	for i in NIGHT_TUBES.size():
		_night_attach(root, night_tubes[i], NIGHT_TUBES[i], NIGHT_TUBE_E)
	print("[osm-chandni] district tris=%d stalls=%d poles=%d wires=%d boards=%d nightlit=%d lamppools=%d lanes=ok" % [gm.tris,
			anchors.size(), poles, wires, boards, nightlit,
			_night_lights.size()])
	print("[osm-chandni] stall signage texts=%d hi_en=%d hi=%d en=%d pa=%d (language mix, issue #437)" % [
			sign_hi_en + sign_hi + sign_en + sign_pa, sign_hi_en,
			sign_hi, sign_en, sign_pa])
	# Street furniture sweep (issue #447, gate 4): every placed
	# piece re-checked — y-band, stall separation on both local
	# axes, pole clearance. furn_bad must stay 0.
	var furn_bad := 0
	for fb: Dictionary in furn:
		var y0f: float = fb["y0"]
		if y0f < -0.02 or y0f > 0.08:
			furn_bad += 1
			sweep_notes.append("furniture y0=%.2f out of band" % y0f)
		var cf: Vector3 = fb["c"]
		var uf: Vector3 = fb["u"]
		var vf: Vector3 = fb["v"]
		var htf: float = fb["ht"]
		var hff: float = fb["hf"]
		for sb: Dictionary in stall_boxes:
			var t3c: Vector3 = sb["t3"]
			var f3c: Vector3 = sb["f3"]
			var hdc: float = sb["hd"]
			var relc: Vector3 = cf - sb["pos"]
			var etc: float = absf(uf.dot(t3c)) * htf \
					+ absf(vf.dot(t3c)) * hff
			var efc: float = absf(uf.dot(f3c)) * htf \
					+ absf(vf.dot(f3c)) * hff
			if absf(relc.dot(t3c)) < 1.3 + etc \
					and absf(relc.dot(f3c)) < hdc + efc:
				furn_bad += 1
				sweep_notes.append(
						"furniture@%.1f,%.1f overlaps counter" % [
								cf.x, cf.z])
		for pp: Vector2 in pole_pts:
			var relq := Vector3(pp.x - cf.x, 0.0, pp.y - cf.z)
			if absf(relq.dot(uf)) < htf + 0.10 \
					and absf(relq.dot(vf)) < hff + 0.10:
				furn_bad += 1
				sweep_notes.append(
						"furniture@%.1f,%.1f hits pole %.1f,%.1f" % [
								cf.x, cf.z, pp.x, pp.y])
	# Street food sweep (issue #449, gate 4): re-verify every food
	# piece — stall separation on both local axes, pole clearance,
	# furniture-rect clearance. food_bad must stay 0.
	var food_bad := 0
	for fc: Dictionary in foods:
		var cfs: Vector3 = fc["c"]
		var ufs: Vector3 = fc["u"]
		var vfs: Vector3 = fc["v"]
		var htfs: float = fc["ht"]
		var hffs: float = fc["hf"]
		for sb: Dictionary in stall_boxes:
			var t3d: Vector3 = sb["t3"]
			var f3d: Vector3 = sb["f3"]
			var hdd: float = sb["hd"]
			var reld: Vector3 = cfs - sb["pos"]
			var etd: float = absf(ufs.dot(t3d)) * htfs \
					+ absf(vfs.dot(t3d)) * hffs
			var efd: float = absf(ufs.dot(f3d)) * htfs \
					+ absf(vfs.dot(f3d)) * hffs
			if absf(reld.dot(t3d)) < 1.3 + etd \
					and absf(reld.dot(f3d)) < hdd + efd:
				food_bad += 1
				sweep_notes.append(
						"food@%.1f,%.1f overlaps counter" % [
								cfs.x, cfs.z])
		for pp: Vector2 in pole_pts:
			var relr := Vector3(pp.x - cfs.x, 0.0, pp.y - cfs.z)
			if absf(relr.dot(ufs)) < htfs + 0.10 \
					and absf(relr.dot(vfs)) < hffs + 0.10:
				food_bad += 1
				sweep_notes.append(
						"food@%.1f,%.1f hits pole %.1f,%.1f" % [
								cfs.x, cfs.z, pp.x, pp.y])
		for fb: Dictionary in furn:
			var relg := Vector3(fb["c"].x - cfs.x, 0.0,
					fb["c"].z - cfs.z)
			if absf(relg.dot(ufs)) < fb["ht"] + htfs \
					and absf(relg.dot(vfs)) < fb["hf"] + hffs:
				food_bad += 1
				sweep_notes.append(
						"food@%.1f,%.1f overlaps furniture" % [
								cfs.x, cfs.z])
	print("[osm-chandni] street food carts=%d tandoors=%d chai=%d skipped=%d fallback=%d sweep_bad=%d (issues #449, #453)" % [
			fcarts, tandoors, chai_ct, food_skipped, food_fb, food_bad])
	print("[osm-chandni] street furniture shelters=%d bins=%d jboxes=%d skipped=%d fallback=%d sweep_bad=%d (issues #447, #455)" % [
			shelters, bins, jboxes, furn_skipped, furn_fb, furn_bad])
	print("[osm-chandni] clutter crates=%d sacks=%d skipped=%d sweep_bad=%d (placement sweep, issue #439)" % [
			clut_crates, clut_sacks, clut_skipped, sweep_bad])
	for note: String in sweep_notes:
		print("[osm-chandni] sweep violation: %s" % note)

	var am := ArrayMesh.new()
	_surface(am, gb, MeshTools.shared_material(EARTH))
	_surface(am, b, asphalt_mat)
	var roads_mi := MeshInstance3D.new()
	roads_mi.mesh = am
	roads_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(roads_mi)
	return root


## Night & neon (issue #435): attach one emissive batch — its own
## mesh so the material can glow after dark, shadows off, registered
## for the dusk-curve driver (set_night).
static func _night_attach(root: Node3D, batch: MeshTools, col: Color,
		energy: float) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 0.0
	m.roughness = 0.4
	var mesh := batch.build_mesh()
	if mesh.get_surface_count() == 0:
		return
	for surf in mesh.get_surface_count():
		mesh.surface_set_material(surf, m)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	_night_mats.append(m)
	_night_energies.append(energy)


## One sagging wire between two points (issue #419): two thin
## 4-sided cylinders meeting at a dipped midpoint — the overhead
## tangle look at a handful of triangles per run.
static func _wire(gm, a: Vector3, b: Vector3, col: Color,
		dip: float) -> void:
	var mid := (a + b) / 2.0 - Vector3(0.0, dip, 0.0)
	for pair in [[a, mid], [mid, b]]:
		var p0: Vector3 = pair[0]
		var p1: Vector3 = pair[1]
		var d := p1 - p0
		var l := d.length()
		if l < 0.08:
			continue
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.028
		cyl.bottom_radius = 0.028
		cyl.height = l
		cyl.radial_segments = 4
		var up := d / l
		var x := up.cross(Vector3.UP)
		if x.length_squared() < 0.001:
			x = Vector3.RIGHT
		else:
			x = x.normalized()
		var z := x.cross(up).normalized()
		gm.add_mesh(cyl, Transform3D(Basis(x, up, z),
				(p0 + p1) / 2.0), col)


## One painted trade pictogram on a sign board (issue #419):
## diya, tailor's scissors, cloth bolts, a sweets grid or a lotus,
## drawn proud of the board face. Board-local frame: +Z faces the
## street. No text — pictogram boards read at street distance and
## dodge the SubViewport render trap under software GL.
static func _board_pictogram(gm, rng: RandomNumberGenerator,
		bpos: Vector3, yaw5: float) -> void:
	var gold := Color(0.95, 0.78, 0.25)
	var cream := Color(0.95, 0.92, 0.82)
	var red := Color(0.85, 0.20, 0.15)
	var pink := Color(0.88, 0.52, 0.60)
	var bbase := Transform3D(Basis(Vector3.UP, yaw5), bpos)
	var pict := rng.randi() % 5
	if pict == 0:
		# diya: shallow bowl + a tilted flame
		var bowl := CylinderMesh.new()
		bowl.top_radius = 0.17
		bowl.bottom_radius = 0.10
		bowl.height = 0.09
		bowl.radial_segments = 8
		gm.add_mesh(bowl, bbase * Transform3D(Basis(),
				Vector3(0.0, -0.1, 0.07)), gold)
		var flame := BoxMesh.new()
		flame.size = Vector3(0.07, 0.2, 0.05)
		gm.add_mesh(flame, bbase * Transform3D(
				Basis(Vector3(0, 0, 1), 0.14),
				Vector3(0.0, 0.1, 0.07)), red)
	elif pict == 1:
		# tailor's scissors: two crossed blades
		var blade := BoxMesh.new()
		blade.size = Vector3(0.08, 0.62, 0.05)
		for b6 in [-1, 1]:
			gm.add_mesh(blade, bbase * Transform3D(
					Basis(Vector3(0, 0, 1), 0.55 * b6),
					Vector3(0.0, 0.0, 0.07)), cream)
	elif pict == 2:
		# cloth bolts: two stacked horizontal rolls
		var roll := CylinderMesh.new()
		roll.top_radius = 0.085
		roll.bottom_radius = 0.085
		roll.height = 0.85
		roll.radial_segments = 8
		for r6 in 2:
			gm.add_mesh(roll, bbase * Transform3D(
					Basis(Vector3(0, 0, 1), PI / 2.0),
					Vector3(0.0, -0.06 + 0.18 * r6,
							0.08)), cream if r6 == 0 else red)
	elif pict == 3:
		# sweet box: a mithai grid
		var cube := BoxMesh.new()
		cube.size = Vector3(0.15, 0.15, 0.05)
		for gx in 3:
			for gy in 2:
				gm.add_mesh(cube, bbase * Transform3D(
							Basis(), Vector3(-0.3 + 0.3 * gx,
							-0.08 + 0.27 * gy, 0.07)),
						gold if (gx + gy) % 2 == 0 else red)
	else:
		# lotus: fanned petals + a centre disc
		var petal := BoxMesh.new()
		petal.size = Vector3(0.11, 0.28, 0.05)
		for f6 in 5:
			gm.add_mesh(petal, bbase * Transform3D(
						Basis(Vector3(0, 0, 1), -0.44 + 0.22 * f6),
						Vector3(0.0, 0.0, 0.07)), pink)
		var disc := CylinderMesh.new()
		disc.top_radius = 0.07
		disc.bottom_radius = 0.07
		disc.height = 0.05
		disc.radial_segments = 8
		gm.add_mesh(disc, bbase * Transform3D(
					Basis(Vector3(1, 0, 0), PI / 2.0),
					Vector3(0.0, 0.0, 0.08)), gold)


## Painted stall-board type (issue #437): one or two Label3D lines by
## language mode — Devanagari through Noto Sans Devanagari, Gurmukhi
## through Noto Sans Gurmukhi (both SIL OFL, bundled under
## assets/fonts), English through the default UI font. Painted ink, no
## emission: the slice-3 tube under the awning edge lights it at night.
static func _stall_text(root: Node3D, words: Dictionary,
		mode: String, pos: Vector3, yaw: float, ink: Color) -> void:
	if mode == "hi_en":
		var hi := Label3D.new()
		hi.text = String(words["hi"])
		hi.font = HINDI
		hi.font_size = 38
		hi.modulate = ink
		hi.pixel_size = 0.005
		hi.rotation = Vector3(0.0, yaw, 0.0)
		hi.position = pos + Vector3(0.0, 0.07, 0.0)
		root.add_child(hi)
		var en := Label3D.new()
		en.text = String(words["en"])
		en.font_size = 20
		en.modulate = ink
		en.pixel_size = 0.005
		en.rotation = Vector3(0.0, yaw, 0.0)
		en.position = pos + Vector3(0.0, -0.11, 0.0)
		root.add_child(en)
	elif mode == "hi":
		var h2 := Label3D.new()
		h2.text = String(words["hi"])
		h2.font = HINDI
		h2.font_size = 44
		h2.modulate = ink
		h2.pixel_size = 0.005
		h2.rotation = Vector3(0.0, yaw, 0.0)
		h2.position = pos
		root.add_child(h2)
	elif mode == "pa":
		var pa := Label3D.new()
		pa.text = String(words["pa"])
		pa.font = GURMUKHI
		pa.font_size = 44
		pa.modulate = ink
		pa.pixel_size = 0.005
		pa.rotation = Vector3(0.0, yaw, 0.0)
		pa.position = pos
		root.add_child(pa)
		var pe := Label3D.new()
		pe.text = String(words["en"])
		pe.font_size = 20
		pe.modulate = ink
		pe.pixel_size = 0.005
		pe.rotation = Vector3(0.0, yaw, 0.0)
		pe.position = pos + Vector3(0.0, -0.11, 0.0)
		root.add_child(pe)
	else:
		var e2 := Label3D.new()
		e2.text = String(words["en"])
		e2.font_size = 30
		e2.modulate = ink
		e2.pixel_size = 0.005
		e2.rotation = Vector3(0.0, yaw, 0.0)
		e2.position = pos
		root.add_child(e2)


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
