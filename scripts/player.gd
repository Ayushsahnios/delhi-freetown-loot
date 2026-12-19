extends CharacterBody3D
## Third-person on-foot player driving a rigged CC0 character model
## (assets/characters/). The skeleton's idle/walk/run clips blend by
## ground speed; colors come from the selected legend's def.

const WALK_SPEED := 6.5
const RUN_SPEED := 11.5
const FALL_SAFE_SPEED := 14.0
const MODEL_HEIGHT := 1.78

## Controller weight (issue #387, kills the flimsy): exponential follow
## rates toward the input target — accel, sprint accel, stop and turn.
## Numbers are per-second follow constants (t95 ~= 3/k): walk reaches
## 95% in ~0.29 s, sprint ~0.40 s, a full stop settles in ~0.21 s, a
## 90-degree turn eases in ~0.22 s. Weight, but never lag.
const ACCEL_FOLLOW := 10.5
const ACCEL_SPRINT_FOLLOW := 7.5
const STOP_FOLLOW := 14.0
const AIR_CONTROL := 0.35
const TURN_RATE := 9.0
## Jump (issue #387): 6.2 m/s off the floor — ~0.77 m apex, ~0.50 s of
## air. Enough to clear a kerb or a sleeping cow, not enough to reach
## rooftops.
const JUMP_VY := 6.2

const Chars := preload("res://scripts/characters.gd")
const ShadowBlob := preload("res://scripts/shadowblob.gd")

signal landed_hard(impact_speed: float)
signal stamina_changed(fraction: float)
## Issue #350: fired the moment a defensive bat swing actually starts.
signal bat_swung

## Sprint stamina (issue #154, free-roam feel): the run key burns a
## stamina pool; at empty the legend is winded and held to a walk until
## the bar recovers past the re-arm threshold — sprint, exhaust, recover,
## sprint again, the classic on-foot free-roam rhythm.
const STAMINA_DRAIN := 0.14
const STAMINA_REGEN := 0.22
const STAMINA_REGEN_IDLE := 0.35
const STAMINA_REARM := 0.30

## Street-defense bat (issue #350): procedural wood prop swung in a
## code-tweened arc. Defensive only — peds get shoved/staggered by
## pedestrians.bat_shove, never hurt; police.bat_ping prices the heat.
const BAT_SWING_TIME := 0.38
const BAT_COOLDOWN := 0.9

var stamina := 1.0
var run_boost := 1.0
var controls_enabled := true
## Traction 0..1 — monsoon wetness lowers it, so momentum lags the
## input direction and the character slides a little before gripping.
var grip := 1.0

var _chars := Chars.new()
var _visuals: Array[Node] = []
var _ap: AnimationPlayer = null
var _anims := {}
## Legend personality (issue #121): each legend's idle/walk pace runs
## at its own rate — Sardar Ji unhurried, Riya quick, Monty even.
var _anim_rate := 1.0
var _air_vy := 0.0
var _was_on_floor := true
var _collision_added := false
var _winded := false
var _bat_pivot: Node3D = null
var _bat_tween: Tween = null
var _bat_cd := 0.0
var _bat_anim := false


func setup(def: Dictionary) -> void:
	_build_look(def)
	_ensure_collision()


func swap_character(def: Dictionary) -> void:
	## Character-switch rebuild: replace the model and the per-character
	## stat while keeping this node's identity — collision, velocity and
	## every registration (traffic, peds, police, missions) stay attached.
	for v in _visuals:
		v.queue_free()
	_visuals.clear()
	_ap = null
	_anims = {}
	_build_look(def)


func _build_look(def: Dictionary) -> void:
	if _bat_tween != null:
		# legend swap mid-swing: the pivot is about to be freed —
		# kill the arc before it touches a dead instance
		_bat_tween.kill()
		_bat_tween = null
		_bat_anim = false
	run_boost = 1.18 if String(def.get("id")) == "riya" else 1.0
	_anim_rate = float(def.get("anim_rate", 1.0))
	# Issue 291 Phase 2: legends ride the CC0 Casual candidate pair.
	var path: String = Chars.legend_model(String(def.get("id")))
	# Issue 161: each legend stands at their own height inside the band
	# — stocky Sardar Ji, compact Riya, tall lean Monty.
	var model := _chars.spawn(path, float(def.get("height", MODEL_HEIGHT)))
	ShadowBlob.attach(model, 0.55)
	_chars.dress_legend(model, def)
	_ap = _chars.get_player(model)
	_anims = _chars.anim_names(model)
	_chars.play(_anims, _ap, "idle", 1.0)
	_add(model)
	# built inside _build_look so the bat survives legend swaps
	_add(_build_bat())


func _ensure_collision() -> void:
	if _collision_added:
		return
	_collision_added = true
	var col := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.75
	col.shape = capsule
	col.position.y = 0.875
	add_child(col)


func _add(node: Node) -> void:
	add_child(node)
	_visuals.append(node)


func suspend_for_ride() -> void:
	## Carried by the shuttle (issue #112): the carriage has no floor
	## collision, so a simulating body banks fall speed the whole trip,
	## drops between frames and slams down — or "lands hard" on alight
	## from banked velocity. Park the physics until the ride ends.
	set_physics_process(false)
	velocity = Vector3.ZERO
	_air_vy = 0.0
	_was_on_floor = true


func resume_after_ride() -> void:
	set_physics_process(true)
	velocity = Vector3.ZERO
	_air_vy = 0.0
	_was_on_floor = true


func _physics_process(delta: float) -> void:
	if not is_inside_tree():
		return
	_bat_cd = maxf(_bat_cd - delta, 0.0)
	var input := Vector3.ZERO
	if controls_enabled:
		input = Vector3(
			Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
			0.0,
			Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
		)
	var moving := input.length() > 0.05
	var sprinting := false
	if moving:
		var speed: float = WALK_SPEED
		if Input.is_action_pressed("run") and not _winded:
			speed = RUN_SPEED
			sprinting = true
		speed *= run_boost
		var target := Vector3(input.x * speed, 0.0, input.z * speed)
		# Issue #387: the body ACCELERATES toward the target instead of
		# snapping to it — dry feet grip fast, monsoon-slick streets lag
		# the same follow toward a lower rate, and the air thins it to a
		# suggestion. One curve, three surfaces.
		var follow_dry: float = ACCEL_SPRINT_FOLLOW if sprinting \
				else ACCEL_FOLLOW
		var follow: float = clampf(lerpf(3.5, follow_dry, grip) * delta,
				0.0, 1.0)
		if not is_on_floor():
			follow = clampf(follow * AIR_CONTROL, 0.0, 1.0)
		velocity.x = lerpf(velocity.x, target.x, follow)
		velocity.z = lerpf(velocity.z, target.z, follow)
		# The heading eases toward the move direction (TURN_RATE ~9/s:
		# a 90-degree sweep settles in ~0.22 s) — the old frame-one snap
		# read as a puppet, not a person.
		var want_yaw := atan2(-input.x, -input.z)
		rotation.y = lerp_angle(rotation.y, want_yaw,
				clampf(TURN_RATE * delta, 0.0, 1.0))
	else:
		# Deceleration carries weight too — but stopping stays crisp:
		# follow 14/s settles in ~0.21 s so the legend never ice-skates.
		var stop: float = clampf(lerpf(6.0, STOP_FOLLOW, grip) * delta,
				0.0, 1.0)
		velocity.x = lerpf(velocity.x, 0.0, stop)
		velocity.z = lerpf(velocity.z, 0.0, stop)

	if is_on_floor():
		velocity.y = 0.0
		# Jump (issue #387): press while grounded — the arc is tuned to
		# the feel gates (apex ~0.77 m, air ~0.50 s).
		if controls_enabled and Input.is_action_just_pressed("jump"):
			velocity.y = JUMP_VY
			_air_vy = 0.0
	else:
		velocity.y -= 25.0 * delta
		_air_vy = minf(_air_vy, velocity.y)

	move_and_slide()

	if is_on_floor() and not _was_on_floor:
		var impact := -_air_vy
		if impact > FALL_SAFE_SPEED:
			landed_hard.emit(impact)
		_air_vy = 0.0
	_was_on_floor = is_on_floor()

	_animate(moving)
	_tick_stamina(delta, sprinting, moving)


func _tick_stamina(delta: float, sprinting: bool, moving: bool) -> void:
	var before := stamina
	if sprinting:
		stamina = maxf(stamina - STAMINA_DRAIN * delta, 0.0)
		if is_zero_approx(stamina):
			_winded = true
	else:
		stamina = minf(stamina + (STAMINA_REGEN_IDLE if not moving else STAMINA_REGEN) * delta, 1.0)
		if _winded and stamina >= STAMINA_REARM:
			_winded = false
	if not is_equal_approx(before, stamina):
		stamina_changed.emit(stamina)


func _build_bat() -> Node3D:
	## Procedural cricket bat: cylinder handle + capsule barrel on a
	## grip pivot (de-box compliant, ~260 tris). Rest pose carries it
	## tucked at the right side; swing_bat sweeps the pivot.
	var pivot := Node3D.new()
	pivot.position = Vector3(0.34, 1.02, 0.06)
	pivot.rotation = Vector3(0.25, -0.55, 0.0)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.72, 0.5, 0.3)
	wood.roughness = 0.65
	var grip := MeshInstance3D.new()
	var grip_mesh := CylinderMesh.new()
	grip_mesh.top_radius = 0.022
	grip_mesh.bottom_radius = 0.026
	grip_mesh.height = 0.26
	grip_mesh.radial_segments = 12
	grip.mesh = grip_mesh
	grip.position = Vector3(0.0, 0.13, 0.0)
	grip.material_override = wood
	pivot.add_child(grip)
	var blade := MeshInstance3D.new()
	var blade_mesh := CapsuleMesh.new()
	blade_mesh.radius = 0.045
	blade_mesh.height = 0.62
	blade_mesh.radial_segments = 14
	blade_mesh.rings = 4
	blade.mesh = blade_mesh
	blade.position = Vector3(0.0, 0.55, 0.0)
	blade.material_override = wood
	pivot.add_child(blade)
	_bat_pivot = pivot
	return pivot

func swing_bat() -> bool:
	## Defensive swing (issue #350). True when a swing actually started —
	## false on cooldown or while controls are suspended. The bat only
	## shoves and staggers (never a weapon): main.gd pairs this with
	## pedestrians.bat_shove + police.bat_ping.
	if _bat_pivot == null or _bat_anim or _bat_cd > 0.0 or not controls_enabled:
		return false
	_bat_anim = true
	_bat_cd = BAT_COOLDOWN
	bat_swung.emit()
	var tw := create_tween()
	_bat_tween = tw
	tw.tween_property(_bat_pivot, "rotation:y", 1.45, BAT_SWING_TIME * 0.5).from(-1.1)
	tw.parallel().tween_property(_bat_pivot, "rotation:x", 1.05, BAT_SWING_TIME * 0.5).from(0.25)
	tw.tween_interval(0.06)
	tw.tween_property(_bat_pivot, "rotation:y", -0.55, BAT_SWING_TIME * 0.6)
	tw.parallel().tween_property(_bat_pivot, "rotation:x", 0.25, BAT_SWING_TIME * 0.6)
	tw.tween_callback(func() -> void:
		_bat_anim = false
		_bat_tween = null)
	return true

func _animate(moving: bool) -> void:
	## Blend idle / walk / run by ground speed, feet matching pace.
	if _ap == null:
		return
	var spd := Vector2(velocity.x, velocity.z).length()
	if not moving and spd < 0.6:
		_chars.play(_anims, _ap, "idle", _anim_rate)
	elif spd < (WALK_SPEED * run_boost + RUN_SPEED) * 0.5:
		_chars.play(_anims, _ap, "walk", spd / WALK_SPEED * _anim_rate)
	else:
		_chars.play(_anims, _ap, "run", spd / RUN_SPEED * _anim_rate)
