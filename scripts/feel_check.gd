extends Node
## GTA-FEEL 1 probe (issue #387) — scripted feel harness, run before AND
## after the controller-weight pass on the same commit family. Boots the
## real game headless, drives the real input actions, and measures:
##   walk/sprint accel + decel response, 90-degree turn settle, jump arc
##   (if a jump action exists), vehicle enter/exit latency, bat-swing
##   response, hard-landing impact feedback, camera FOV kick and
##   follow-trail at walk vs sprint.
## The BEFORE run documents the flimsy (instant velocities, snap turns,
## no jump, flat FOV); the AFTER run must show weight without lag.
## Usage: godot --headless --path . res://scenes/feel_check.tscn
## Exit 0 with a FEEL-REPORT block; exit 2 if a core leg FAILS.

const MAIN_SCENE := preload("res://scenes/main.tscn")

const SETTLE := 1.0     ## s of idle before measuring
const T95_WALK_MAX := 0.45 ## s — weight, but responsive
const T95_SPRINT_MAX := 0.7
const T_STOP_MAX := 0.35
const T_TURN_MAX := 0.30
const JUMP_AIR_MIN := 0.40 ## s
const JUMP_AIR_MAX := 0.75
const JUMP_APEX_MIN := 0.7 ## m
const ENTER_MAX := 0.20   ## s from keypress to driving
const EXIT_MAX := 0.20
const SWING_MAX := 0.10
const FOV_KICK_MIN := 4.0  ## degrees walk -> sprint

var main: Node
var player: CharacterBody3D
var cam: Camera3D
var report: Array[String] = []
var fails: int = 0
var _swing_frames := -1
var _hard_land := 0.0


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	main = MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	main._start_game(Game.CHARACTERS[0])
	await get_tree().create_timer(SETTLE).timeout
	player = main.get("player")
	cam = main.get("camera")
	if player == null or cam == null:
		_fail("probe setup: player/camera missing — game did not start")
		_finish()
		return
	player.bat_swung.connect(func() -> void: _swing_frames = _now())
	player.landed_hard.connect(func(v: float) -> void: _hard_land = v)
	# Runway (issue #387): the default spawn sits a block-edge from a
	# facade — the walk leg used to run the player into a wall and
	# measure "steady 0.00 m/s". Park mid-road on the mall stretch with
	# 280 m of clear lane ahead so every leg measures the controller,
	# not the scenery.
	player.global_position = Vector3(6.0, 1.0, 30.0)
	player.velocity = Vector3.ZERO
	await _leg_walk()
	await _leg_stop()
	await _leg_sprint()
	await _leg_turn()
	await _leg_jump()
	await _leg_impact()
	await _leg_vehicle()
	await _leg_swing()
	await _leg_camera()
	_finish()


func _now() -> int:
	return Engine.get_physics_frames()


func _step(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame


func _speed() -> float:
	var v: Vector3 = player.velocity
	return Vector2(v.x, v.z).length()


func _leg_walk() -> void:
	Input.action_press("move_forward")
	var steady := 0.0
	for i in 120: ## 2.0 s ramp+hold to find steady speed
		await get_tree().physics_frame
		steady = _speed()
	var t95 := 0.0
	Input.action_release("move_forward")
	await _step(30)
	Input.action_press("move_forward")
	var start := _now()
	for i in 180:
		await get_tree().physics_frame
		if _speed() >= 0.95 * steady:
			t95 = float(_now() - start) / 60.0
			break
	Input.action_release("move_forward")
	await _step(30)
	report.append("WALK t95=%.3fs steady=%.2fm/s" % [t95, steady])
	if t95 > T95_WALK_MAX:
		_fail("walk accel too mushy: t95 %.3fs > %.2fs" % [t95, T95_WALK_MAX])


func _leg_stop() -> void:
	Input.action_press("move_forward")
	await _step(120)
	var steady := _speed()
	Input.action_release("move_forward")
	var start := _now()
	var t := 0.0
	for i in 180:
		await get_tree().physics_frame
		if _speed() < 0.05 * steady and _speed() < 0.4:
			t = float(_now() - start) / 60.0
			break
	report.append("STOP t=%.3fs (from %.2fm/s)" % [t, steady])
	if t > T_STOP_MAX:
		_fail("stop too slow: %.3fs > %.2fs" % [t, T_STOP_MAX])


func _leg_sprint() -> void:
	Input.action_press("move_forward")
	Input.action_press("run")
	var steady := 0.0
	for i in 180:
		await get_tree().physics_frame
		steady = _speed()
	var t95 := 0.0
	Input.action_release("move_forward")
	Input.action_release("run")
	await _step(60)
	Input.action_press("move_forward")
	Input.action_press("run")
	var start := _now()
	for i in 240:
		await get_tree().physics_frame
		if _speed() >= 0.95 * steady:
			t95 = float(_now() - start) / 60.0
			break
	Input.action_release("move_forward")
	Input.action_release("run")
	await _step(30)
	report.append("SPRINT t95=%.3fs steady=%.2fm/s" % [t95, steady])
	if t95 > T95_SPRINT_MAX:
		_fail("sprint accel too slow: %.3fs > %.2fs" % [t95, T95_SPRINT_MAX])


func _leg_turn() -> void:
	Input.action_press("move_forward")
	Input.action_press("run")
	await _step(90)
	Input.action_release("move_forward")
	Input.action_press("move_right")
	var target := atan2(-1.0, 0.0) ## heading for +x input
	var start := _now()
	var t := 0.0
	var settled := false
	for i in 180:
		await get_tree().physics_frame
		var err := absf(angle_difference(player.rotation.y, target))
		if err < 0.26: ## ~15 deg
			t = float(_now() - start) / 60.0
			settled = true
			break
	Input.action_release("move_right")
	Input.action_release("run")
	await _step(30)
	if settled:
		report.append("TURN90 t=%.3fs" % t)
		if t > T_TURN_MAX:
			_fail("turn settles too slowly: %.3fs > %.2fs" % [t, T_TURN_MAX])
	else:
		report.append("TURN90 NOT SETTLED in 3s")
		_fail("turn never settled within 15 deg in 3s")


func _leg_jump() -> void:
	if not InputMap.has_action("jump"):
		report.append("JUMP MISSING (no jump action — nothing to press)")
		_fail("jump: the game has no jump at all")
		return
	var y0 := player.global_position.y
	Input.action_press("move_forward")
	await _step(30)
	Input.action_press("jump")
	var pressed_at := _now()
	Input.action_release("jump")
	var apex := y0
	var air := 0
	for i in 120:
		await get_tree().physics_frame
		if not player.is_on_floor():
			air += 1
		apex = maxf(apex, player.global_position.y)
	Input.action_release("move_forward")
	var air_s := float(air) / 60.0
	var rise := apex - y0
	report.append("JUMP air=%.3fs apex=%.2fm" % [air_s, rise])
	if air_s < JUMP_AIR_MIN or air_s > JUMP_AIR_MAX or rise < JUMP_APEX_MIN:
		_fail("jump arc off: air %.2fs apex %.2fm (want %.1f-%.1fs, >%.1fm)" %
				[air_s, rise, JUMP_AIR_MIN, JUMP_AIR_MAX, JUMP_APEX_MIN])


func _leg_impact() -> void:
	## Hard-landing feedback: drop from 4 m — landed_hard must fire with
	## a real impact speed (the "hit feedback" leg, plus the fall path).
	_hard_land = 0.0
	player.global_position += Vector3(0.0, 4.0, 0.0)
	velocity_zero()
	for i in 180:
		await get_tree().physics_frame
		if _hard_land > 0.0:
			break
	await _step(30)
	report.append("IMPACT landed_hard=%.1fm/s" % _hard_land)
	if _hard_land <= 0.0:
		_fail("no landed_hard feedback on a 4m drop")


func velocity_zero() -> void:
	var v: Vector3 = player.velocity
	player.velocity = Vector3(0.0, minf(v.y, 0.0), 0.0)


func _leg_vehicle() -> void:
	var autos: Array = main.get("_autos")
	if autos.is_empty():
		report.append("VEHICLE SKIP (no parked autos found)")
		return
	var best: CharacterBody3D = null
	var bd := 1e9
	for a in autos:
		var d: float = (a.global_position - player.global_position).length()
		if d < bd:
			bd = d
			best = a
	## Park the player right beside the closest parked auto so range is
	## not the variable under test — only response latency is.
	player.global_position = best.global_position + Vector3(1.8, 0.0, 1.8)
	velocity_zero()
	await _step(10)
	Input.action_press("interact")
	var start := _now()
	var t_in := 0.0
	for i in 60:
		await get_tree().physics_frame
		if main.get("current_auto") != null:
			t_in = float(_now() - start) / 60.0
			break
	Input.action_release("interact")
	await _step(10)
	Input.action_press("interact")
	var start2 := _now()
	var t_out := 0.0
	for i in 60:
		await get_tree().physics_frame
		if main.get("current_auto") == null:
			t_out = float(_now() - start2) / 60.0
			break
	Input.action_release("interact")
	await _step(10)
	report.append("VEHICLE enter=%.3fs exit=%.3fs" % [t_in, t_out])
	if t_in <= 0.0 or t_in > ENTER_MAX:
		_fail("vehicle enter latency: %.3fs" % t_in)
	if t_out <= 0.0 or t_out > EXIT_MAX:
		_fail("vehicle exit latency: %.3fs" % t_out)


func _leg_swing() -> void:
	_swing_frames = -1
	var pressed_at := _now()
	Input.action_press("swing")
	for i in 30:
		await get_tree().physics_frame
		if _swing_frames >= 0:
			break
	Input.action_release("swing")
	if _swing_frames < 0:
		report.append("SWING NO RESPONSE in 0.5s")
		_fail("bat swing never started within 0.5s of the keypress")
	else:
		var t := float(_swing_frames - pressed_at) / 60.0
		report.append("SWING t=%.3fs" % t)
		if t > SWING_MAX:
			_fail("bat swing response: %.3fs > %.2fs" % [t, SWING_MAX])
	## Cooldown honesty, both sides (issue #387 probe fix): a press 0.3 s
	## into the 0.9 s cooldown must be refused; a press after it expires
	## must connect. (The un-awaited-_step version of this leg only ever
	## tested the refusal, by accident of same-frame execution.)
	await _step(18) ## 0.3 s — inside the cooldown
	var inside := player.call("swing_bat") as bool
	if inside:
		_fail("bat swing cooldown broken — second swing started inside the window")
	else:
		report.append("SWING cooldown holds inside 0.3s")
	await _step(72) ## 1.2 s more — past the 0.9 s cooldown
	var outside := player.call("swing_bat") as bool
	if not outside:
		_fail("bat swing never re-arms after the cooldown")
	else:
		report.append("SWING re-arms after cooldown")


func _leg_camera() -> void:
	## The earlier legs drained the stamina pool — stand still until the
	## legend is fully recovered, or the "sprint" phase walks (winded)
	## and the FOV kick never engages. The lens is what's under test.
	while float(player.get("stamina")) < 0.999:
		await _step(30)
	## The vehicle leg parks the player beside an auto off the runway —
	## walk/sprint phases from there hit facades and the lens never sees
	## speed. Back to the open mall stretch.
	player.global_position = Vector3(6.0, 1.0, 30.0)
	player.velocity = Vector3.ZERO
	Input.action_press("move_forward")
	await _step(150) ## 2.5 s settle at walk
	var fov_walk := cam.fov
	var dist_walk := (cam.global_position - player.global_position).length()
	Input.action_release("move_forward")
	await _step(60)
	Input.action_press("move_forward")
	Input.action_press("run")
	await _step(240) ## 4 s settle at sprint
	var fov_run := cam.fov
	var dist_run := (cam.global_position - player.global_position).length()
	Input.action_release("move_forward")
	Input.action_release("run")
	await _step(30)
	var kick := fov_run - fov_walk
	report.append("CAMERA fov=%.1f->%.1f (kick %.1f) dist=%.2f->%.2f" %
			[fov_walk, fov_run, kick, dist_walk, dist_run])
	if kick < FOV_KICK_MIN:
		_fail("no FOV kick at sprint: %.1f deg (want >= %.1f)" % [kick, FOV_KICK_MIN])


func _fail(msg: String) -> void:
	fails += 1
	report.append("  FAIL: " + msg)


func _finish() -> void:
	print("=== FEEL-REPORT ===")
	for line in report:
		print(line)
	print("=== FEEL-RESULT: %s (fails=%d) ===" %
			["PASS" if fails == 0 else "FAIL", fails])
	# Let the last prints flush before exit.
	await get_tree().process_frame
	get_tree().quit(0 if fails == 0 else 2)
