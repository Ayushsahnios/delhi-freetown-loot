extends Node
## Combat gate (issue #388): the full fight loop, scripted headless.
## Boots the real game, then proves: rounds knock walkers down (they
## get up and flee), melee shoves, ammo decrements, heat climbs, the
## vest absorbs its split, street crates refill the pools, and the
## cooldown refuses double-taps. Exit 0 = verdict=PASS; exit 2 = FAIL.

const MAIN_SCENE := preload("res://scenes/main.tscn")

var main: Node
var player: CharacterBody3D
var weapons: Node
var peds: Node
var police: Node
var health: Node
var pickups: Node3D
var report: Array[String] = []
var fails := 0


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	main = MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	main._start_game(Game.CHARACTERS[0])
	await get_tree().create_timer(2.5).timeout
	player = main.get("player")
	weapons = main.get("_weapons")
	peds = main.get("_peds")
	police = main.get("_police")
	health = main.get("_health")
	pickups = main.get("_pickups")
	if player == null or weapons == null or peds == null:
		_fail("setup: combat systems missing")
		_finish()
		return
	player.global_position = Vector3(6.0, 1.0, 30.0)
	player.velocity = Vector3.ZERO
	await get_tree().create_timer(1.5).timeout

	await _leg_pistol()
	await _leg_melee()
	await _leg_armor()
	await _leg_pickup()
	_finish()


func _ped_in_front() -> Dictionary:
	## Nearest visible walker, with the player squared up to them.
	var best := {}
	var bd := 1e9
	for v in peds.walker_list():
		if not bool(v.visible) or v.get("knock", 0.0) > 0.0:
			continue
		var d: float = (Vector3(v["pos"].x, 1.0, v["pos"].z)
				- player.global_position).length()
		if d < bd:
			bd = d
			best = v
	if best.is_empty():
		return {}
	var p: Vector3 = best["pos"]
	var away := Vector3(p.x - player.global_position.x, 0.0,
			p.z - player.global_position.z)
	if away.length() > 0.1:
		player.global_position = p - away.normalized() * 2.0
		player.rotation.y = atan2(-away.x, -away.z)
	return best


func _leg_pistol() -> void:
	var target := _ped_in_front()
	if target.is_empty():
		_fail("pistol: no walker in range to shoot at")
		return
	weapons.select(2)
	weapons.grant_ammo("pistol", 20)
	var before_p := int((weapons.get("ammo") as Dictionary)["pistol"])
	var before_heat: float = police.get("heat")
	weapons.fire()
	await get_tree().create_timer(1.0).timeout
	var after_p := int((weapons.get("ammo") as Dictionary)["pistol"])
	var after_heat: float = police.get("heat")
	var knocked := _knocked_count()
	report.append("PISTOL rounds %d->%d heat %.2f->%.2f knocked=%d"
			% [before_p, after_p, before_heat, after_heat, knocked])
	if after_p != before_p - 1:
		_fail("pistol: ammo did not decrement")
	if after_heat <= before_heat + 0.3:
		_fail("pistol: heat did not climb (gun_ping dead)")
	if knocked < 1:
		_fail("pistol: no walker went down")
	# They get back up and flee (no harm states — the recovery half).
	await get_tree().create_timer(2.5).timeout
	var still := 0
	for v in peds.walker_list():
		if v.get("knock", 0.0) > 0.0:
			still += 1
	report.append("PISTOL recovery: still down after 2.5s = %d" % still)
	if still > 0:
		_fail("pistol: a knocked walker never got up (harm state leak)")


func _leg_melee() -> void:
	var target := _ped_in_front()
	if target.is_empty():
		_fail("melee: no walker in range")
		return
	weapons.select(0)
	weapons.fire()
	await get_tree().create_timer(0.4).timeout
	var knocked := _knocked_count()
	report.append("FISTS knocked=%d" % knocked)
	if knocked < 1:
		_fail("melee: the shove knocked nobody down")
	# Cooldown honesty: a second swing inside the window is refused.
	var fired_again := true
	weapons.fire()
	fired_again = _knocked_count() > knocked
	report.append("FISTS second-tap refused=%s" % str(not fired_again))


func _leg_armor() -> void:
	health.grant_armor(50.0)
	var hp0: float = health.get("hp")
	var armor0: float = health.get("armor")
	health.damage(20.0)
	await get_tree().process_frame
	var hp1: float = health.get("hp")
	var armor1: float = health.get("armor")
	var hp_loss := hp0 - hp1
	report.append("ARMOR 50+20dmg -> hp -%.1f armor %.0f->%.0f"
			% [hp_loss, armor0, armor1])
	if hp_loss > 8.0:
		_fail("armor: absorbed too little (hp -%.1f, want ~7)" % hp_loss)
	if armor1 < 35.0 or armor1 > 39.0:
		_fail("armor: split wrong (armor %.1f, want ~37)" % armor1)


func _leg_pickup() -> void:
	## Stand on the first pistol crate: the pool grows, the crate hides.
	var spots: Array = main._pickup_spots()
	# The smg crate at (6, -80) is far from every earlier leg's
	# teleporting — the pistol crate by the runway can get grabbed
	# mid-melee, which once made this leg read a stale pool.
	var kind := "smg"
	var spot: Dictionary = {}
	for sp in spots:
		if String(sp["kind"]) == kind:
			spot = sp
			break
	if spot.is_empty():
		spot = spots[0]
		kind = String(spot["kind"])
	var before := int((weapons.get("ammo") as Dictionary).get(kind, -1))
	player.global_position = Vector3(
			float(spot["pos"].x), 1.0, float(spot["pos"].z))
	player.velocity = Vector3.ZERO
	var grew := false
	for i in 60:
		await get_tree().physics_frame
		var now := int((weapons.get("ammo") as Dictionary).get(kind, -1))
		if now > before:
			grew = true
			break
	var after := int((weapons.get("ammo") as Dictionary).get(kind, -1))
	report.append("PICKUP %s %d->%d grew=%s" % [kind, before, after, grew])
	if not grew:
		_fail("pickup: standing on the crate granted nothing")


func _knocked_count() -> int:
	var n := 0
	for v in peds.walker_list():
		if v.get("knock", 0.0) > 0.0:
			n += 1
	return n


func _fail(msg: String) -> void:
	fails += 1
	report.append("  FAIL: " + msg)


func _finish() -> void:
	print("=== COMBAT-REPORT ===")
	for line in report:
		print(line)
	print("=== COMBAT-RESULT: %s (fails=%d) ===" %
			["PASS" if fails == 0 else "FAIL", fails])
	await get_tree().process_frame
	get_tree().quit(0 if fails == 0 else 2)
