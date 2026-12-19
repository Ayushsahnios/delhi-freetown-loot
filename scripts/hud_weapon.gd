extends Control
## Weapon HUD slot (issue #388): the current tool's silhouette + ammo
## count, right-anchored under the cash counter in the top-right column
## (SA DNA: weapon + rounds sit with the money). Icons are drawn, not
## fonts — four little silhouettes, one glance each.

var _weapons: Node = null
var _idx := 0
var _ammo_p := 0
var _ammo_s := 0


func setup(weapons: Node) -> void:
	_weapons = weapons
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -140.0
	offset_top = 108.0
	offset_right = -16.0
	offset_bottom = 136.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if weapons != null:
		weapons.weapon_changed.connect(func(i: int) -> void:
			_idx = i
			queue_redraw())
		weapons.ammo_changed.connect(func(_k: String, _c: int) -> void:
			_refresh_ammo())
	_refresh_ammo()


func _refresh_ammo() -> void:
	if _weapons == null:
		return
	var a: Dictionary = _weapons.get("ammo")
	_ammo_p = int(a.get("pistol", 0))
	_ammo_s = int(a.get("smg", 0))
	queue_redraw()


func _process(_delta: float) -> void:
	# Ammo can also change through pickups wiring (grant_ammo emits), but
	# polling keeps the slot honest through every path cheaply.
	if _weapons != null and Engine.get_physics_frames() % 12 == 0:
		_refresh_ammo()


func _draw() -> void:
	var def: Dictionary = _weapons.def() if _weapons != null else {}
	if def.is_empty():
		return
	var icon := String(def.get("icon", "fist"))
	var ink := Color(1.0, 0.94, 0.78)
	_draw_icon(icon, Vector2(120.0, 8.0), ink)
	var label := String(def.get("name", ""))
	var ammo_txt := ""
	# Mag layer (issue #395): loaded count + reserve, RACKING mid-reload.
	if (icon == "pistol" or icon == "smg") and _weapons != null:
		var magst: Dictionary = _weapons.mag_state(
				String(def.get("ammo", "")))
		ammo_txt = "%d/%d" % [int(magst["mag"]), int(magst["pool"])]
		if float(magst["reloading"]) > 0.0:
			ammo_txt = "RACKING…"
	var line := label if ammo_txt == "" else "%s  ·  %s" % [label, ammo_txt]
	# Name + count, right-aligned to the column edge, outlined.
	var w := ThemeDB.fallback_font.get_string_size(line,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, UiStyle.PT_SMALL).x
	draw_string(ThemeDB.fallback_font, Vector2(114.0 - w + 1.5, 26.5),
			line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, UiStyle.PT_SMALL,
			UiStyle.OUTLINE)
	draw_string(ThemeDB.fallback_font, Vector2(114.0 - w, 25.0), line,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, UiStyle.PT_SMALL, ink)


func _draw_icon(kind: String, at: Vector2, col: Color) -> void:
	## Little silhouettes: fist (knuckle square), bat (tapered bar),
	## pistol (L receiver + barrel), SMG (longer L + mag). Drawn twice —
	## dark offset pass then fill — for the outline vocabulary.
	var pts_fist := PackedVector2Array([at + Vector2(2.0, 6.0),
			at + Vector2(14.0, 6.0), at + Vector2(14.0, 15.0),
			at + Vector2(2.0, 15.0)])
	var pts_bat := PackedVector2Array([at + Vector2(4.0, 17.0),
			at + Vector2(10.0, 17.0), at + Vector2(22.0, 1.0),
			at + Vector2(15.0, 1.0)])
	var pts_pistol := PackedVector2Array([at + Vector2(2.0, 8.0),
			at + Vector2(26.0, 8.0), at + Vector2(26.0, 12.0),
			at + Vector2(12.0, 12.0), at + Vector2(12.0, 19.0),
			at + Vector2(6.0, 19.0), at + Vector2(6.0, 12.0),
			at + Vector2(2.0, 12.0)])
	var pts_smg := PackedVector2Array([at + Vector2(0.0, 8.0),
			at + Vector2(28.0, 8.0), at + Vector2(28.0, 11.0),
			at + Vector2(16.0, 11.0), at + Vector2(16.0, 21.0),
			at + Vector2(9.0, 21.0), at + Vector2(9.0, 11.0),
			at + Vector2(0.0, 11.0)])
	match kind:
		"fist":
			_poly(pts_fist, col)
		"bat":
			_poly(pts_bat, col)
		"pistol":
			_poly(pts_pistol, col)
		"smg":
			_poly(pts_smg, col)
			_rect(at + Vector2(2.0, 3.0), Vector2(20.0, 3.0), col)


func _rect(at: Vector2, size: Vector2, col: Color) -> void:
	draw_rect(Rect2(at + Vector2(1.2, 1.2), size), UiStyle.OUTLINE)
	draw_rect(Rect2(at, size), col)


func _poly(pts: PackedVector2Array, col: Color) -> void:
	var off := PackedVector2Array()
	for p in pts:
		off.append(p + Vector2(1.2, 1.2))
	draw_colored_polygon(off, UiStyle.OUTLINE)
	draw_colored_polygon(pts, col)
