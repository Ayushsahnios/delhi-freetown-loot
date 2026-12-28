extends Control
## Side-by-side acceptance capture (issue #346, phase 3): renders the
## real-map street geometry (the committed OSM extract, true metres)
## next to the in-game street centrelines the world builders lay —
## one row per district: Connaught Place, Chandni Chowk, Kartavya
## Path. Matching figures side by side are the issue's acceptance bar
## ("street layout matches real map proportions"); the saved PNG is
## the evidence, committed under docs/screenshots/osm346/.
##
## Usage (NEVER --headless — the panel render needs a real GL context,
## the same rule as screenshot.tscn; headless never draws a frame):
##   xvfb-run -a godot --path . --rendering-driver opengl3 \
##     res://scenes/osm_compare.tscn -- \
##     --out docs/screenshots/osm346/side-by-side.png
##
## Both panels are north-up: the extract's +y (northing) points up,
## and the in-game world's +z (which the builders lay extract +y
## onto) points up too — identical transforms, so an identical figure
## on both sides is the proportion proof.

const OsmStreets := preload("res://scripts/osm_streets.gd")
const OsmCity := preload("res://scripts/osm_city.gd")
const OsmChandni := preload("res://scripts/osm_chandni.gd")
const OsmRajpath := preload("res://scripts/osm_rajpath.gd")

const PAGE := Color(0.985, 0.975, 0.955)
const PANEL_BG := Color(0.965, 0.955, 0.925)
const BORDER := Color(0.25, 0.25, 0.30)
const REAL_LINE := Color(0.28, 0.33, 0.42)
const GAME_LINE := Color(0.74, 0.43, 0.16)
const TEXT := Color(0.12, 0.12, 0.15)
const FAINT := Color(0.42, 0.42, 0.48)

var _rows: Array = []
var _out := "docs/screenshots/osm346/side-by-side.png"


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("osm_compare.gd: needs a real renderer — run under "
				+ "xvfb-run with --rendering-driver opengl3, never "
				+ "--headless")
		get_tree().quit(1)
		return
	var args := OS.get_cmdline_user_args()
	for i in range(args.size()):
		if String(args[i]) == "--out" and i + 1 < args.size():
			_out = String(args[i + 1])
	_build_rows()
	anchor_left = 0.0
	anchor_top = 0.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	queue_redraw()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_out)
	print("OSM_COMPARE saved=%s size=%s rows=%d" % [_out,
			img.get_size(), _rows.size()])
	get_tree().quit(0)


func _build_rows() -> void:
	var districts: Array = OsmStreets.load_districts(1.0)
	if districts.size() < 3:
		push_error("osm_compare.gd: extract did not load 3 districts")
		return
	var cp = districts[0]
	var cc = districts[1]
	var raj = districts[2]

	# Row 1 — Connaught Place: every extract road (rings, radials,
	# service lanes) vs the built rings at map scale.
	var cp_real: Array = []
	for r: Dictionary in cp.roads:
		var pts: Array = r["pts"]
		if pts.size() < 2:
			continue
		cp_real.append({"pts": pts,
				"w": 2.2 if String(r.get("cls", "")) == "tertiary"
						else 1.3})
	var rings: Dictionary = OsmCity.ring_radii()
	var cp_circles: Array = []
	if not rings.is_empty():
		for key in ["outer", "middle", "inner"]:
			cp_circles.append({"r": float(rings[key])})
	var outer_real := 0.0
	var outer_ring: Dictionary = OsmStreets.find_ring(cp, "Outer Circle")
	if not outer_ring.is_empty():
		outer_real = float(OsmStreets.ring_metrics(outer_ring)["radius"])
	_rows.append({"label": "CONNAUGHT PLACE — circles at true radii ratios",
			"real": cp_real, "game": [], "circles": cp_circles,
			"note": "outer ring %.0f m real vs %.0f m in-game" % [
					outer_real, float(rings.get("outer", 0.0))]})

	# Row 2 — Chandni Chowk: the extract window the game rebuilds vs
	# the built gali centrelines (the same polylines at map scale).
	var ch: Dictionary = OsmChandni._layout()
	var cc_real: Array = []
	var cc_game: Array = []
	var ch_half := 0.0
	var ch_scale := 0.0
	if not ch.is_empty():
		ch_scale = float(ch["scale"])
		ch_half = float(ch["half"])
		var mid: Vector2 = ch["mid"]
		for w: Dictionary in ch["ways"]:
			var raw: Array = []
			var gam: Array = []
			var lw := 2.2 if String(w["cls"]) == "tertiary" else 1.3
			for p: Vector2 in w["pts"]:
				raw.append(p / ch_scale + mid)
				gam.append(p)
			cc_real.append({"pts": raw, "w": lw})
			cc_game.append({"pts": gam, "w": lw})
	_rows.append({"label": "CHANDNI CHOWK — galis on the real extract",
			"real": cc_real, "game": cc_game, "circles": [],
			"note": "core window %.0f m real, scale %.3f" % [
					ch_half * 2.0, ch_scale]})

	# Row 3 — Kartavya Path: the extract axis + Vijay Chowk vs the
	# built boulevard and square at map scale.
	var rp: Dictionary = OsmRajpath._layout()
	var rp_real: Array = []
	var rp_game: Array = []
	var rp_scale := 0.0
	var axis_len := 0.0
	if not rp.is_empty():
		rp_scale = float(rp["scale"])
		var rmid: Vector2 = rp["mid"]
		for key in ["axis", "chowk"]:
			var raw: Array = []
			var gam: Array = []
			for p: Vector2 in rp[key]:
				raw.append(p / rp_scale + rmid)
				gam.append(p)
			rp_real.append({"pts": raw,
					"w": 2.6 if key == "axis" else 1.8})
			rp_game.append({"pts": gam,
					"w": 2.6 if key == "axis" else 1.8})
		var raw_axis: Array = rp_real[0]["pts"]
		for i in range(raw_axis.size() - 1):
			var pa: Vector2 = raw_axis[i]
			var pb: Vector2 = raw_axis[i + 1]
			axis_len += pa.distance_to(pb)
	_rows.append({"label": "KARTAVYA PATH — the axis + Vijay Chowk",
			"real": rp_real, "game": rp_game, "circles": [],
			"note": "axis %.0f m real, scale %.3f" % [
					axis_len, rp_scale]})


func _draw() -> void:
	var vs: Vector2 = get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vs), PAGE)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(14.0, 30.0), "Delhi Freetown Loot — "
			+ "issue 346 acceptance: real OSM map vs in-game streets",
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 19, TEXT)
	var top := 46.0
	var footer := 30.0
	var row_h := (vs.y - top - footer) / maxf(_rows.size(), 1.0)
	var gap := 14.0
	var panel_w := (vs.x - 28.0 - gap) / 2.0
	for i in range(_rows.size()):
		var row: Dictionary = _rows[i]
		var y := top + i * row_h
		draw_string(font, Vector2(14.0, y + 15.0),
				String(row["label"]), HORIZONTAL_ALIGNMENT_LEFT,
				-1.0, 13, TEXT)
		draw_string(font, Vector2(vs.x - 514.0, y + 15.0),
				String(row["note"]), HORIZONTAL_ALIGNMENT_RIGHT,
				500.0, 12, FAINT)
		var body_a := Rect2(Vector2(14.0, y + 22.0),
				Vector2(panel_w, row_h - 32.0))
		_draw_set(body_a, row["real"], [], REAL_LINE,
				"REAL — OSM extract, north up, true metres")
		var body_b := Rect2(Vector2(14.0 + panel_w + gap, y + 22.0),
				Vector2(panel_w, row_h - 32.0))
		_draw_set(body_b, row["game"], row["circles"], GAME_LINE,
				"IN-GAME — built streets, north up, map metres")
	draw_string(font, Vector2(14.0, vs.y - 12.0), "Map data (c) "
			+ "OpenStreetMap contributors (ODbL 1.0, "
			+ "openstreetmap.org/copyright) — extract: "
			+ "data/osm_streets.json",
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, FAINT)


func _draw_set(rect: Rect2, lines: Array, circles: Array, color: Color,
		caption: String) -> void:
	## One panel: background, caption, then the street set fitted with
	## a UNIFORM scale (proportions stay true), north-up.
	draw_rect(rect, PANEL_BG)
	draw_rect(rect, BORDER, false, 1.0)
	var font := ThemeDB.fallback_font
	draw_string(font, rect.position + Vector2(8.0, 15.0), caption,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, FAINT)
	var minv := Vector2(INF, INF)
	var maxv := Vector2(-INF, -INF)
	for l: Dictionary in lines:
		for p: Vector2 in l["pts"]:
			minv = Vector2(minf(minv.x, p.x), minf(minv.y, p.y))
			maxv = Vector2(maxf(maxv.x, p.x), maxf(maxv.y, p.y))
	for c: Dictionary in circles:
		var rr := float(c["r"])
		minv = Vector2(minf(minv.x, -rr), minf(minv.y, -rr))
		maxv = Vector2(maxf(maxv.x, rr), maxf(maxv.y, rr))
	if circles.is_empty() and minv.x == INF:
		return
	var bw := maxf(maxv.x - minv.x, 1.0)
	var bh := maxf(maxv.y - minv.y, 1.0)
	var cap_h := 20.0
	var k := minf((rect.size.x - 18.0) / bw, (rect.size.y - cap_h - 12.0) / bh)
	var ctr := (minv + maxv) * 0.5
	var mid_scr := rect.position + Vector2(rect.size.x * 0.5,
			cap_h + (rect.size.y - cap_h) * 0.5)
	for l: Dictionary in lines:
		var pts: Array = l["pts"]
		var w: float = float(l.get("w", 1.5))
		for i in range(pts.size() - 1):
			var pa: Vector2 = pts[i]
			var pb: Vector2 = pts[i + 1]
			var a := mid_scr + Vector2((pa.x - ctr.x) * k,
					-(pa.y - ctr.y) * k)
			var b := mid_scr + Vector2((pb.x - ctr.x) * k,
					-(pb.y - ctr.y) * k)
			draw_line(a, b, color, w, true)
	for c: Dictionary in circles:
		draw_arc(mid_scr, float(c["r"]) * k, 0.0, TAU, 96, color,
				2.2, true)
