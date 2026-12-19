extends Node
## Combat core (issue #388): every street argument, SA DNA, no gore.
## Four tools — fists, cricket bat, pistol, SMG — soft lock-on aims at
## the nearest walker ahead (C cycles), Z / right trigger fires.
## Rounds knock walkers down (they get up and bolt); the crowd scatters
## from gunfire; heat climbs. Ammo comes from street pickups; the vest
## (health.gd) eats 65% of incoming damage. Melee stays defensive.

signal weapon_changed(idx: int)
signal ammo_changed(kind: String, count: int)

const LOCK_RANGE := 20.0
const LOCK_CONE := 0.45        ## dot(forward, to_target) minimum
const MELEE_KNOCK_R := 2.4
const TRACER_LIFE := 0.06

const WEAPONS := [
	{"id": "fists", "name": "FISTS", "melee": true, "rate": 0.45,
			"ammo": "", "icon": "fist"},
	{"id": "bat", "name": "BAT", "melee": true, "rate": 0.9,
			"ammo": "", "icon": "bat"},
	{"id": "pistol", "name": "PISTOL", "melee": false, "rate": 0.34,
			"ammo": "pistol", "icon": "pistol"},
	{"id": "smg", "name": "SMG", "melee": false, "rate": 0.09,
			"ammo": "smg", "auto": true, "icon": "smg"},
]

var current := 0
var ammo := {"pistol": 12, "smg": 0}
## Mag layer (issue #395): the pool stays the source of truth; the mag
## is the loaded count with an auto + manual (F6) reload beat.
const MAG_SIZES := {"pistol": 8, "smg": 30}
const RELOAD_TIME := 0.9
var mags := {"pistol": 8, "smg": 30}
var _reloading := 0.0
var _reload_kind := ""

var _player: CharacterBody3D = null
var _peds: Node = null
var _police: Node = null
var _audio: Node = null
var _toast: Callable = Callable()
var _shake: Callable = Callable()
var _cd := 0.0
var _lock: Dictionary = {}
var _lock_valid := false
var _gun_node: Node3D = null
var _muzzle: OmniLight3D = null
var _muzzle_t := 0.0
var _tracer: MeshInstance3D = null
var _tracer_t := 0.0
var _marker: MeshInstance3D = null
var _rng := RandomNumberGenerator.new()


func link(player: CharacterBody3D, peds: Node, police: Node, audio: Node,
		toast: Callable, shake: Callable) -> void:
	_player = player
	_peds = peds
	_police = police
	_audio = audio
	_toast = toast
	_shake = shake
	_build_gun()
	_build_marker()


func _process(delta: float) -> void:
	if _player == null:
		return
	_cd = maxf(_cd - delta, 0.0)
	if _reloading > 0.0:
		_reloading = maxf(_reloading - delta, 0.0)
		if _reloading <= 0.0:
			_finish_reload()
	if _muzzle_t > 0.0:
		_muzzle_t = maxf(_muzzle_t - delta, 0.0)
		if _muzzle != null:
			_muzzle.light_energy = 0.0 if _muzzle_t <= 0.0 else 2.6
	if _tracer_t > 0.0:
		_tracer_t = maxf(_tracer_t - delta, 0.0)
		if _tracer != null and _tracer_t <= 0.0:
			_tracer.visible = false
	for i in range(WEAPONS.size()):
		if Input.is_action_just_pressed("weapon_%d" % (i + 1)):
			select(i)
			return
	if Input.is_action_just_pressed("cycle_lock"):
		cycle_lock()
	if Input.is_action_just_pressed("reload"):
		_begin_reload(String(def().get("ammo", "")), true)
	if Input.is_action_pressed("fire"):
		var def: Dictionary = WEAPONS[current]
		if def.get("auto", false) or Input.is_action_just_pressed("fire"):
			fire()
	_update_lock()


## ---------------------------------------------------------------- state

func select(idx: int) -> void:
	idx = clampi(idx, 0, WEAPONS.size() - 1)
	if idx == current:
		return
	current = idx
	weapon_changed.emit(current)
	if _gun_node != null:
		_gun_node.visible = String(WEAPONS[idx]["id"]) in ["pistol", "smg"]
	if _toast.is_valid():
		_toast.call(String(WEAPONS[idx]["name"]))


func def() -> Dictionary:
	return WEAPONS[current]


func grant_ammo(kind: String, count: int) -> void:
	if not ammo.has(kind):
		return
	ammo[kind] = int(ammo[kind]) + count
	if int(mags.get(kind, 0)) <= 0 and _reloading <= 0.0:
		# Fresh crate into an empty gun: the mag fills without ceremony.
		mags[kind] = mini(int(ammo[kind]), int(MAG_SIZES[kind]))
	ammo_changed.emit(kind, int(ammo[kind]))


func _begin_reload(kind: String, manual: bool) -> void:
	## Reload beat (issue #395): 0.9 s of rack time — mag-out click,
	## then the mag-in clack lands with the counter. F6 forces it early.
	if _reloading > 0.0 or not MAG_SIZES.has(kind):
		return
	if int(mags[kind]) >= int(MAG_SIZES[kind]) and manual:
		return
	if int(ammo[kind]) <= 0:
		if manual and _toast.is_valid():
			_toast.call("NOTHING TO RELOAD — the pocket is empty")
		return
	_reloading = RELOAD_TIME
	_reload_kind = kind
	if _audio != null and _audio.has_method("reload_click"):
		_audio.reload_click(false)


func _finish_reload() -> void:
	var kind := _reload_kind
	_reload_kind = ""
	if not MAG_SIZES.has(kind):
		return
	if int(ammo[kind]) <= 0:
		return
	mags[kind] = mini(int(ammo[kind]), int(MAG_SIZES[kind]))
	ammo_changed.emit(kind, int(ammo[kind]))
	if _audio != null and _audio.has_method("reload_click"):
		_audio.reload_click(true)


func mag_state(kind: String) -> Dictionary:
	## HUD/gate view: loaded + reserve.
	return {"mag": int(mags.get(kind, 0)),
			"pool": int(ammo.get(kind, 0)),
			"reloading": _reloading}


## ---------------------------------------------------------------- firing

func fire() -> void:
	if _player == null or _cd > 0.0:
		return
	var def: Dictionary = WEAPONS[current]
	_cd = float(def["rate"])
	if bool(def["melee"]):
		_fire_melee(def)
		return
	var kind := String(def["ammo"])
	if _reloading > 0.0:
		return
	if int(mags[kind]) <= 0:
		# Auto-reload (issue #395): mag runs dry — rack a fresh one if
		# the pool has anything left, else say so.
		if int(ammo[kind]) > 0:
			_begin_reload(kind, false)
			_cd = 0.2
		else:
			if _toast.is_valid():
				_toast.call("OUT OF ROUNDS — find an ammo crate")
			_cd = 0.25
		return
	if int(ammo[kind]) <= 0:
		if _toast.is_valid():
			_toast.call("OUT OF ROUNDS — find an ammo crate")
		_cd = 0.25
		return
	ammo[kind] = int(ammo[kind]) - 1
	mags[kind] = int(mags[kind]) - 1
	ammo_changed.emit(kind, int(ammo[kind]))
	_shoot(def, kind)


func _fire_melee(def: Dictionary) -> void:
	## Fists/bat: defensive — shove and knock down, nobody is hurt. The
	## bat keeps its own swing animation; fists get a fast double-nudge.
	if String(def["id"]) == "bat":
		if not _player.call("swing_bat"):
			_cd = 0.0
			return
	var fwd := -_player.global_transform.basis.z
	var hit_pos := _player.global_position + fwd * MELEE_KNOCK_R
	# Aim assist: square up to the lock target first.
	if _lock_valid and not _lock.is_empty() and _lock.has("pos"):
		var to_t: Vector3 = _lock["pos"] - _player.global_position
		if to_t.length() < MELEE_KNOCK_R + 1.2:
			_player.rotation.y = atan2(-to_t.x, -to_t.z)
			hit_pos = _player.global_position + to_t.normalized() \
					* MELEE_KNOCK_R
	var down: int = _peds.knockdown_at(hit_pos, MELEE_KNOCK_R)
	if down > 0 and _audio != null:
		_audio.impact_tick()
	if _toast.is_valid() and down > 0:
		_toast.call("SHOVED %d DOWN — nobody hurt" % down)


func _shoot(def: Dictionary, kind: String) -> void:
	var fwd := -_player.global_transform.basis.z
	var from: Vector3 = _player.global_position + Vector3(0.0, 1.35, 0.0) \
			+ fwd * 0.6
	# Aim assist: square up to the lock target, hits resolve on them.
	var hit: Dictionary = {}
	if _lock_valid and not _lock.is_empty() and _lock.has("pos"):
		var to_t: Vector3 = _lock["pos"] + Vector3(0.0, 1.0, 0.0) - from
		if to_t.length() <= LOCK_RANGE + 2.0:
			_player.rotation.y = atan2(-to_t.x, -to_t.z)
			hit = _lock
	var to: Vector3 = hit["pos"] + Vector3(0.0, 1.0, 0.0) \
			if not hit.is_empty() else from + fwd * LOCK_RANGE
	# Fire the world: crack, flash, tracer, heat, panic.
	if _audio != null:
		_audio.gunshot(String(def["id"]))
	if _police != null and _police.has_method("gun_ping"):
		if _police.gun_ping(_player.global_position) and _toast.is_valid():
			_toast.call("Shots fired — heat rising")
	if _peds != null:
		_peds.gun_panic(_player.global_position)
	_flash_muzzle()
	_show_tracer(from, to)
	if _shake.is_valid():
		_shake.call(0.14 if kind == "pistol" else 0.1)
	# Resolve: lock hit, else the nearest walker near the line.
	if not hit.is_empty():
		if _peds.knockdown_at(hit["pos"], 3.0) > 0 and _audio != null:
			_audio.impact_tick()
		return
	var best: Dictionary = {}
	var best_d := 1.6
	for v in _peds.walker_list():
		if not bool(v.visible) or v.knock > 0.0:
			continue
		var rel: Vector3 = v["pos"] + Vector3(0.0, 1.0, 0.0) - from
		var d := rel.length()
		if d > LOCK_RANGE:
			continue
		var along := rel.normalized().dot(fwd)
		if along < 0.85:
			continue
		var perp := (rel - fwd * rel.dot(fwd)).length()
		if perp < best_d:
			best_d = perp
			best = v
	if not best.is_empty():
		if _peds.knockdown_at(best["pos"], 3.0) > 0 and _audio != null:
			_audio.impact_tick()


## ---------------------------------------------------------------- lock-on

func _update_lock() -> void:
	_lock_valid = false
	if _lock.is_empty() or not _peds.walker_list().has(_lock) \
			or not bool(_lock.get("visible", false)) \
			or _lock.get("knock", 0.0) > 0.0:
		_lock = _acquire(0)
	else:
		var d: float = (_lock["pos"] - _player.global_position).length()
		if d > LOCK_RANGE + 4.0:
			_lock = _acquire(0)
		else:
			_lock_valid = true
	if _marker != null:
		_marker.visible = _lock_valid
		if _lock_valid:
			_marker.global_position = _lock["pos"] \
					+ Vector3(0.0, 1.95, 0.0)
			_marker.rotate_y(get_process_delta_time() * 2.0)


func _acquire(after: int) -> Dictionary:
	if _player == null:
		return {}
	var fwd := -_player.global_transform.basis.z
	var cands: Array = []
	for v in _peds.walker_list():
		if not bool(v.visible) or v.get("knock", 0.0) > 0.0:
			continue
		var rel: Vector3 = v["pos"] - _player.global_position
		var d := rel.length()
		if d > LOCK_RANGE or d < 0.6:
			continue
		if rel.normalized().dot(fwd) < LOCK_CONE:
			continue
		cands.append({"v": v, "d": d})
	if cands.is_empty():
		return {}
	cands.sort_custom(func(a, b) -> bool: return a["d"] < b["d"])
	var pick: int = clampi(after, 0, cands.size() - 1)
	return cands[pick]["v"]


func cycle_lock() -> void:
	if _player == null:
		return
	var fwd := -_player.global_transform.basis.z
	var cands: Array = []
	for v in _peds.walker_list():
		if not bool(v.visible) or v.get("knock", 0.0) > 0.0:
			continue
		var rel: Vector3 = v["pos"] - _player.global_position
		var d := rel.length()
		if d > LOCK_RANGE or d < 0.6:
			continue
		if rel.normalized().dot(fwd) < LOCK_CONE:
			continue
		cands.append({"v": v, "d": d})
	if cands.is_empty():
		_lock = {}
		return
	cands.sort_custom(func(a, b) -> bool: return a["d"] < b["d"])
	var idx := 0
	for i in range(cands.size()):
		if cands[i]["v"] == _lock:
			idx = i
			break
	_lock = cands[(idx + 1) % cands.size()]["v"]


func lock_target() -> Dictionary:
	return _lock if _lock_valid else {}


## ---------------------------------------------------------------- visuals

func _build_gun() -> void:
	## Procedural shooter: receiver box + barrel cylinder held at the
	## right hand line. The SMG gets a longer barrel + magazine stub.
	_gun_node = Node3D.new()
	_gun_node.name = "GunRig"
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.12, 0.14)
	mat.roughness = 0.45
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.35, 0.36, 0.4)
	metal.roughness = 0.3
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.09, 0.16, 0.34)
	body.mesh = bm
	body.position = Vector3(0.0, 0.0, -0.1)
	body.material_override = mat
	_gun_node.add_child(body)
	var barrel := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.022
	cm.bottom_radius = 0.022
	cm.height = 0.3
	barrel.mesh = cm
	barrel.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	barrel.position = Vector3(0.0, 0.05, -0.32)
	barrel.material_override = metal
	_gun_node.add_child(barrel)
	var mag := MeshInstance3D.new()
	var mm := BoxMesh.new()
	mm.size = Vector3(0.05, 0.18, 0.07)
	mag.mesh = mm
	mag.position = Vector3(0.0, -0.15, -0.06)
	mag.material_override = metal
	_gun_node.add_child(mag)
	_muzzle = OmniLight3D.new()
	_muzzle.light_color = Color(1.0, 0.82, 0.4)
	_muzzle.omni_range = 7.0
	_muzzle.light_energy = 0.0
	_muzzle.position = Vector3(0.0, 0.05, -0.5)
	_gun_node.add_child(_muzzle)
	# Hold line: right hand height, ahead of the hip.
	_gun_node.position = Vector3(0.34, 1.18, -0.18)
	_gun_node.visible = false
	_player.add_child(_gun_node)


func _build_marker() -> void:
	## Soft lock-on marker: a slowly spinning gold ring above the
	## target's head — SA DNA, one glance says who the rounds want.
	_marker = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.34
	tm.outer_radius = 0.4
	_marker.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.85, 0.2)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.85, 0.2)
	mat.emission_energy_multiplier = 1.4
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_marker.material_override = mat
	_marker.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_marker.visible = false
	add_child(_marker)


func _flash_muzzle() -> void:
	_muzzle_t = 0.05
	if _muzzle != null:
		_muzzle.light_energy = 2.6


func _show_tracer(from: Vector3, to: Vector3) -> void:
	if _tracer == null:
		_tracer = MeshInstance3D.new()
		var qm := BoxMesh.new()
		qm.size = Vector3(0.02, 0.02, 1.0)
		_tracer.mesh = qm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.9, 0.5)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.9, 0.5)
		mat.emission_energy_multiplier = 3.0
		_tracer.material_override = mat
		add_child(_tracer)
	var d := to - from
	if d.length() < 0.4:
		return
	_tracer.global_position = (from + to) / 2.0
	_tracer.look_at(to, Vector3.UP)
	_tracer.scale = Vector3(1.0, 1.0, d.length())
	_tracer.visible = true
	_tracer_t = TRACER_LIFE
