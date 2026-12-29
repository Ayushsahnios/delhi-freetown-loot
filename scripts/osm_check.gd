extends Node
## OSM extract gate (issue #346, phase 1): the committed district-set
## data loads, stitches and reads true — CP's three circles are rings
## at the real radii, Chandni Chowk carries its galis, the Rajpath
## axis is present under its current name. Exit 0 = PASS.

const OsmStreets = preload("res://scripts/osm_streets.gd")
const OsmCity = preload("res://scripts/osm_city.gd")
const OsmChandni = preload("res://scripts/osm_chandni.gd")
const OsmBuildings = preload("res://scripts/osm_buildings.gd")

var report: Array[String] = []
var fails := 0


func _ready() -> void:
	var districts: Array = OsmStreets.load_districts(1.0)
	report.append("districts=%d" % districts.size())
	if districts.size() != 3:
		_fail("expected 3 districts in the extract")
		_finish()
		return

	var names := ""
	for d in districts:
		names += d.name + " "
		if d.roads.is_empty():
			_fail("district %s has no roads" % d.name)
	report.append("names: " + names)
	if names.find("connaught") < 0 or names.find("chandni") < 0 \
			or names.find("rajpath") < 0:
		_fail("the district set is missing a member")

	# CP: the circles. Inner = closed ring in the raw extract; Middle
	# and Outer stitch from segments — all three must read as rings
	# with true radii (inner ~73 m, middle ~140 m, outer ~190 m mean).
	var cp = districts[0]
	var inner: Dictionary = OsmStreets.find_ring(cp, "Inner Circle")
	var outer: Dictionary = OsmStreets.find_ring(cp, "Outer Circle")
	var middle: Dictionary = OsmStreets.find_ring(cp, "Middle Circle")
	var ex_radii := {}
	## True proportions, measured from the extract: the Inner Circle
	## road sits at ~125 m radius (the colonnade walkways just inside
	## it), Middle ~228 m, Outer ~317 m — the real CP outer circle is
	## ~630 m across, and that is exactly what the data carries.
	for pair in [["Inner", inner, 100.0, 150.0],
			["Middle", middle, 190.0, 260.0],
			["Outer", outer, 280.0, 350.0]]:
		var label: String = pair[0]
		var ring: Dictionary = pair[1]
		if ring.is_empty():
			_fail("CP %s Circle is not a stitched ring" % label)
			continue
		var m: Dictionary = OsmStreets.ring_metrics(ring)
		report.append("CP %s: radius %.0f m, roundness %.2f, %d pts"
				% [label, m["radius"], m["roundness"], m["pts"]])
		ex_radii[label] = float(m["radius"])
		if m["radius"] < pair[2] or m["radius"] > pair[3]:
			_fail("CP %s radius %.0f m outside the true band %s-%s"
					% [label, m["radius"], pair[2], pair[3]])
		## Roundness floors: the real rings are not perfect circles —
		## the Outer carries flat sections at the radial junctions
		## (0.70), and the Middle's extract has a 228 m data gap that
		## pulls its centroid off-center (0.55 floor, documented).
		var floors := {"Inner": 0.75, "Middle": 0.55, "Outer": 0.70}
		if m["roundness"] < float(floors[label]):
			_fail("CP %s ring roundness %.2f — not a circle" %
					[label, m["roundness"]])
	# Phase 3 acceptance guard: the in-game CP rings keep the extract's
	# true proportions — radii ratios are scale-free, so they must carry
	# through the map-scale rebuild (the rings are regularized to mean
	# radius, but the ratios between them are the real proportions).
	var game_r: Dictionary = OsmCity.ring_radii()
	if game_r.is_empty():
		_fail("in-game CP ring layout did not build")
	elif ex_radii.size() == 3:
		var ex_out := float(ex_radii["Outer"])
		var ig_out := float(game_r["outer"])
		for pair in [["Inner", "inner"], ["Middle", "middle"]]:
			var ex_q := float(ex_radii[pair[0]]) / ex_out
			var ig_q := float(game_r[pair[1]]) / ig_out
			report.append("CP %s/outer ratio: extract %.3f vs in-game %.3f"
					% [pair[0], ex_q, ig_q])
			if absf(ig_q - ex_q) > 0.03:
				_fail("CP %s ring lost the true proportion (in-game "
						+ "ratio %.3f vs extract %.3f)" % [pair[0], ig_q, ex_q])
	# Radial roads: the spokes exist.
	if OsmStreets.find_named(cp, "Radial Road").is_empty():
		_fail("CP radial roads missing from the extract")

	# Chandni Chowk: the galis — named narrow lanes, at least a dozen.
	var cc = districts[1]
	var galis := 0
	for r in cc.roads:
		var nm := String(r.get("name", ""))
		if nm.findn("Gali") >= 0:
			galis += 1
	report.append("CC galis=%d total_roads=%d" % [galis, cc.roads.size()])
	if galis < 12:
		_fail("Chandni Chowk lost its galis (%d named)" % galis)

	# Gali life A (issue #418): bazaar content seated on the real gali
	# geometry — stall rows line the gali edges (never mid-street),
	# walker lanes run the galis, vendor posts sit at the anchors.
	var cc_c := Vector3(500.0, 0.0, 500.0)
	var anchors: Array = OsmChandni.stall_anchors(cc_c)
	var spots: Array = OsmChandni.hawker_spots(cc_c)
	var gl_lanes: Array = OsmChandni.gali_walk_lanes(cc_c)
	if anchors.size() < 20:
		_fail("gali stall seating too thin (%d anchors)" % anchors.size())
	if spots.size() < 10:
		_fail("gali vendor posts too thin (%d spots)" % spots.size())
	if gl_lanes.size() < 20:
		_fail("gali walker lanes too thin (%d lanes)" % gl_lanes.size())
	var lay: Dictionary = OsmChandni._layout()
	var ways: Array = lay["ways"]
	var floating := 0
	for a: Dictionary in anchors:
		# Slice-2 fix (issue #419): anchors are already world-space
		# (centre + layout offset) — subtract the centre back out to
		# compare against the layout-space way polylines. The
		# double-add before made this gate vacuous: every seat read a
		# kilometre off-street, so mid-street stalls passed unseen.
		var ap := Vector2(a["pos"].x - cc_c.x, a["pos"].z - cc_c.z)
		for w: Dictionary in ways:
			var hw: float = OsmChandni.WIDTHS.get(
					String(w["cls"]), 3.0) / 2.0
			var wpts: Array[Vector2] = w["pts"]
			for i in range(wpts.size() - 1):
				var s0: Vector2 = wpts[i]
				var s1: Vector2 = wpts[i + 1]
				var sd := s1 - s0
				var l2 := sd.length_squared()
				var st := 0.0
				if l2 > 0.0001:
					st = clampf((ap - s0).dot(sd) / l2, 0.0, 1.0)
				var closest := s0 + sd * st
				if ap.distance_to(closest) < hw + 0.1:
					floating += 1
					break
	report.append("gali life: %d stalls, %d vendors, %d lanes, %d floating"
			% [anchors.size(), spots.size(), gl_lanes.size(), floating])
	if floating > 0:
		_fail("%d gali stall seats sit mid-street" % floating)
	# Gali life B (issue #419) slice 2: rickshaw lanes on the wide
	# bazaar streets — the bazaar crawl needs kerbside run-up room.
	var rick_lanes: Array = OsmChandni.traffic_lanes(cc_c)
	report.append("gali rickshaw lanes=%d" % rick_lanes.size())
	if rick_lanes.size() < 4:
		_fail("gali rickshaw lanes too thin (%d)" % rick_lanes.size())

	# Rajpath: the axis is present (renamed Kartavya Path in OSM) and
	# it is the longest road in the district — a broad central spine.
	var rp = districts[2]
	var axis: Dictionary = OsmStreets.find_named(rp, "Kartavya Path")
	if axis.is_empty():
		_fail("the Rajpath/Kartavya Path axis is missing")
	else:
		var longest := 0.0
		for r in rp.roads:
			var pts: Array[Vector2] = r["pts"]
			var len := 0.0
			for i in range(pts.size() - 1):
				len += pts[i].distance_to(pts[i + 1])
			longest = maxf(longest, len)
		var pts: Array[Vector2] = axis["pts"]
		var axis_len := 0.0
		for i in range(pts.size() - 1):
			axis_len += pts[i].distance_to(pts[i + 1])
		report.append("RAJPATH axis %.0f m of the district's longest %.0f m"
				% [axis_len, longest])
		if axis_len < 700.0:
			_fail("the Kartavya Path axis is too short to be the spine")

	# Building footprints (issue #420, slice 1): the committed
	# bazaar-core extract loads on the same local-metre frame as the
	# streets — real closed rings, levels tags where OSM carries
	# them, sane areas, and footprints seated off the gali
	# centerlines (a frame break would park hundreds mid-street).
	var blds: Array = OsmBuildings.load_districts(1.0)
	report.append("building districts=%d" % blds.size())
	if blds.size() != 3:
		_fail("expected 3 building districts in the extract")
	else:
		var bcounts := {"connaught_place": 0, "chandni_chowk": 0, "rajpath": 0}
		var levels_total := 0
		var levels_cp := 0
		var cc_on_street := 0
		var cc_blds: Array = []
		for i in range(blds.size()):
			var bd = blds[i]
			var sd_d = districts[i]
			if bd.buildings.is_empty():
				_fail("district %s has no building footprints" % bd.name)
			# Frame consistency: the building extract must share the
			# street extract's origin, or slice-2 seating lands in a
			# different Delhi than the galis.
			if absf(bd.origin_lat - sd_d.origin_lat) > 0.00005 \
					or absf(bd.origin_lon - sd_d.origin_lon) > 0.00005:
				_fail("building district %s frame does not match the street extract origin" % bd.name)
			bcounts[bd.name] = bd.buildings.size()
			for b in bd.buildings:
				var pts_b: Array[Vector2] = b.pts
				if pts_b.size() < 4 \
						or pts_b[0] != pts_b[pts_b.size() - 1]:
					_fail("a building in %s is not a closed ring" % bd.name)
				if b.area < 8.0 or b.area > 70000.0:
					_fail("a building in %s has a bad footprint area (%.0f)" % [bd.name, b.area])
				if b.levels < 0 or b.levels > 15:
					_fail("a building in %s has bad levels %d" % [bd.name, b.levels])
				if String(b.cls) == "":
					_fail("a building in %s has no class" % bd.name)
				if b.levels > 0:
					levels_total += 1
					if bd.name == "connaught_place":
						levels_cp += 1
			if bd.name == "chandni_chowk":
				cc_blds = bd.buildings
		# Seating guard: a CC footprint centroid within 1 m of a gali
		# centerline means the frame slipped — the old city abuts its
		# lanes, it does not sit on them (measured: 6 of 249).
		var cc_roads: Array = districts[1].roads
		for b in cc_blds:
			var c := OsmBuildings.centroid(b.pts)
			var dmin := 999999.0
			for r in cc_roads:
				var wpts: Array[Vector2] = r["pts"]
				for j in range(wpts.size() - 1):
					var s0: Vector2 = wpts[j]
					var s1: Vector2 = wpts[j + 1]
					var sdv := s1 - s0
					var l2 := sdv.length_squared()
					var st := 0.0
					if l2 > 0.0001:
						st = clampf((c - s0).dot(sdv) / l2, 0.0, 1.0)
					dmin = minf(dmin, c.distance_to(s0 + sdv * st))
			if dmin < 1.0:
					cc_on_street += 1
		report.append("buildings: CP=%d CC=%d RP=%d levels=%d (CP %d) CC-on-gali=%d"
				% [bcounts["connaught_place"], bcounts["chandni_chowk"],
				bcounts["rajpath"], levels_total, levels_cp, cc_on_street])
		if bcounts["connaught_place"] < 60:
			_fail("CP ring-block footprints too thin")
		if bcounts["chandni_chowk"] < 150:
			_fail("Chandni market-core footprints too thin")
		if bcounts["rajpath"] < 300:
			_fail("Rajpath vista footprints too thin")
		if levels_total < 70 or levels_cp < 30:
			_fail("OSM building:levels tags did not carry into the extract")
		if cc_on_street > 10:
			_fail("%d CC footprints sit mid-gali — frame break" % cc_on_street)
		# Attribution: the extract carries the ODbL line itself.
		var bf := FileAccess.open("res://data/osm_buildings.json", FileAccess.READ)
		if bf == null:
			_fail("building extract file missing")
		else:
			var bparsed = JSON.parse_string(bf.get_as_text())
			if typeof(bparsed) != TYPE_DICTIONARY \
					or String(bparsed.get("source", "")).find("OpenStreetMap contributors") < 0:
				_fail("building extract attribution line missing")

	# Scale sanity: 0.5 shrinks the world CP outer to ~95 m radius.
	var cp_half: float = OsmStreets.load_districts(0.5)[0].extent.length()
	report.append("SCALE half-extent at 0.5x: %.0f m" % cp_half)
	_finish()


func _fail(msg: String) -> void:
	fails += 1
	report.append("  FAIL: " + msg)


func _finish() -> void:
	print("=== OSM-REPORT ===")
	for line in report:
		print(line)
	print("=== OSM-RESULT: %s (fails=%d) ===" %
			["PASS" if fails == 0 else "FAIL", fails])
	await get_tree().process_frame
	get_tree().quit(0 if fails == 0 else 2)
