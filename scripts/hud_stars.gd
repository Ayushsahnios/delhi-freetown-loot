extends Control
## The wanted readout (issue #398, audit U6): "WANTED" + star glyphs
## drawn as real five-point polygons instead of ASCII asterisks, with
## a dark rim so the gold survives noon skies. The caller keeps its
## blink/pulse logic — modulate and scale behave like any Control.
## Right-anchored: set_stars() only changes the glyph row.

const GOLD := Color(1.0, 0.83, 0.25)
const RIM := Color(0.02, 0.02, 0.04, 0.85)
const STAR_R := 9.0
const STAR_GAP := 21.0
const TEXT_PT := 24
const MAX_STARS := 6

var _stars := 0

func _ready() -> void:
	custom_minimum_size = Vector2(230.0, 34.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func set_stars(s: int) -> void:
	if s == _stars:
		return
	_stars = clampi(s, 0, MAX_STARS)
	visible = _stars > 0
	queue_redraw()

func _draw() -> void:
	if _stars <= 0:
		return
	# "WANTED" reads once; the glyph row carries the count.
	var w := _text_with_rim(Vector2(0.0, 24.0), "WANTED  ",
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, TEXT_PT, GOLD)
	var x := w + 2.0
	for i in _stars:
		_star(Vector2(x + STAR_GAP * i + STAR_R, 17.0))

func _star(center: Vector2) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		var r: float = STAR_R if k % 2 == 0 else STAR_R * 0.45
		var a: float = -PI / 2.0 + TAU * float(k) / 10.0
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, RIM)
	# Inset pass = the rim: same star ~2.5 px smaller in gold on top —
	# thick enough to read against noon facades (vision pass 2).
	var inner := PackedVector2Array()
	for k in 10:
		var r: float = (STAR_R - 2.5) if k % 2 == 0 else (STAR_R - 2.5) * 0.45
		var a: float = -PI / 2.0 + TAU * float(k) / 10.0
		inner.append(center + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(inner, GOLD)

func _text_with_rim(pos: Vector2, text: String, align: int,
		width: float, pt: int, col: Color) -> float:
	draw_string(ThemeDB.fallback_font, pos + Vector2(2.5, 2.5), text,
			align, width, pt, RIM)
	draw_string(ThemeDB.fallback_font, pos, text, align, width, pt, col)
	return ThemeDB.fallback_font.get_string_size(text,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, pt).x
