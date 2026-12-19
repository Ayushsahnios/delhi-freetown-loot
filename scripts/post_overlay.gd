extends CanvasLayer
## Post-process overlay (issue #392, PS2-realism pass): a soft vignette
## and animated film grain over the world, under every HUD layer. Both
## are procedural — no textures shipped, everything generated once at
## boot. Subtle by design: this reads as a graded frame, not a filter.

const UiStyle = preload("res://scripts/ui_style.gd")

const VIGNETTE_STRENGTH := 0.34
const GRAIN_STRENGTH := 0.055
const GRAIN_SIZE := 256

var _grain_rect: TextureRect
var _grain_tex: ImageTexture
var _t := 0.0


func _ready() -> void:
	layer = 9
	_build_vignette()
	_build_grain()


func _build_vignette() -> void:
	## Radial darkening at the frame edges — CRT-corner memory, subtle.
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.colors = PackedColorArray([
			Color(0.0, 0.0, 0.0, 0.0),
			Color(0.0, 0.0, 0.0, VIGNETTE_STRENGTH * 0.25),
			Color(0.0, 0.0, 0.0, VIGNETTE_STRENGTH),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 512
	tex.height = 512
	var rect := TextureRect.new()
	rect.texture = tex
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)


func _build_grain() -> void:
	## Monochrome film grain: one noise tile, jittered every frame.
	var img := Image.create(GRAIN_SIZE, GRAIN_SIZE, false,
			Image.FORMAT_L8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261219
	for y in range(GRAIN_SIZE):
		for x in range(GRAIN_SIZE):
			img.set_pixel(x, y, Color(
					float(rng.randi() % 256) / 255.0, 0.0, 0.0))
	_grain_tex = ImageTexture.create_from_image(img)
	_grain_rect = TextureRect.new()
	_grain_rect.texture = _grain_tex
	# Cover the frame four-fold so one tile's pattern never reads as a
	# pattern; the jitter sells the "living grain" feel.
	_grain_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_grain_rect.stretch_mode = TextureRect.STRETCH_TILE
	_grain_rect.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_grain_rect.modulate = Color(1.0, 1.0, 1.0, GRAIN_STRENGTH)
	_grain_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_grain_rect)


func _process(delta: float) -> void:
	# Jitter the grain tile every ~2 frames at full speed; scale with
	# delta so slow rigs still get fresh grain at a fair rate.
	_t += delta
	if _t < 0.033:
		return
	_t = 0.0
	_grain_rect.position = Vector2(randi() % GRAIN_SIZE,
			randi() % GRAIN_SIZE) - Vector2(GRAIN_SIZE, GRAIN_SIZE)
