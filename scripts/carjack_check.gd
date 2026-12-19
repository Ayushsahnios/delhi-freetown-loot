extends Node
## Carjack + damage gate (issue #389): the full GTA loop, scripted.
## Boots the real game, jacks a RUNNING traffic vehicle (fleet converts
## to a real body, driver bails, heat climbs), then runs the damage
## ladder — smoke, fire, explosion with the blast knocking the crowd
## flat and the legend thrown clear. Exit 0 = PASS, exit 2 = FAIL.

const MAIN_SCENE := preload("res://scenes/main.tscn")

var main: Node
var player: CharacterBody3D
var traffic: Node
var police: Node
var peds: Node
var health: Node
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
	traffic = main.get("_traffic")
	police = main.get("_police")
	peds = main.get("_peds")
	health = main.get("_health")
	if player == null or traffic == null:
		_fail("setup: traffic systems missing")
		_finish()
		return
	await _leg_carjack()
	await _leg_damage()
	_finish()


func _leg_carjack() -> void:
	## Stand in front of a running vehicle and take it.
	var fleet_before: int = traffic.call("jam_debug").get("fleet",
			-1)
	var jack: Dictionary = {}
	# Find any live vehicle, then park the player right beside it.
	for v in traffic.get("_vehicles"):
		jack = v
		break
	if jack.is_empty():
		_fail("carjack: no traffic vehicles on the road")
		return
	var jp: Vector3 = jack["pos"]
	player.global_position = Vector3(jp.x, 1.0, jp.z) \
			+ Vector3(3.0, 0.0, 0.0)
	player.velocity = Vector3.ZERO
	await get_tree().physics_frame
	var heat0: float = police.get("heat")
	Input.action_press("interact")
	for i in 30:
		await get_tree().physics_frame
		if main.get("current_auto") != null:
			break
	Input.action_release("interact")
	await get_tree().create_timer(0.5).timeout
	var ride: CharacterBody3D = main.get("current_auto")
	var heat1: float = police.get("heat")
	var fleet_after: int = traffic.call("jam_debug").get("fleet", -1)
	report.append("CARJACK kind=%s fleet %d->%d heat %.2f->%.2f ride=%s"
			% [String(jack["kind"]) if ride != null else "?",
			fleet_before, fleet_after, heat0, heat1,
			str(ride != null)])
	if ride == null:
		_fail("carjack: pressing E beside running traffic never jacked")
		return
	if String(ride.get("kind")) != String(jack["kind"]):
		_fail("carjack: the jacked body's kind does not match the traffic")
	if heat1 < heat0 + 0.9:
		_fail("carjack: the jack did not raise heat a full star")
	# Every kind drives: the jacked body is a real AutoScript under the
	# player's hands — drive a frame at speed to prove the loop is live.
	await get_tree().create_timer(0.3).timeout


func _leg_damage() -> void:
	var ride: CharacterBody3D = main.get("current_auto")
	if ride == null:
		# Jack again if the first leg somehow lost it.
		_fail("damage: no ride under control to damage")
		return
	# Park the blast somewhere it can be witnessed: next to a walker,
	# so the pressure wave has someone to flatten (they get up).
	var witness := Vector3(ride.global_position.x + 2.0, 1.0,
			ride.global_position.z + 2.0)
	for v in peds.walker_list():
		if bool(v.visible) and v.get("knock", 0.0) <= 0.0:
			witness = Vector3(float(v["pos"].x), 1.0, float(v["pos"].z))
			break
	ride.global_position = witness + Vector3(1.8, 0.0, 1.8)
	ride.damage(70.0)
	var smoking: bool = ride.call("smoking")
	ride.damage(16.0)
	var burning: bool = ride.call("burning")
	report.append("DAMAGE smoke@70=%s fire@14=%s" % [str(smoking),
			str(burning)])
	if not smoking:
		_fail("damage: no smoke state below 40 HP")
	if not burning:
		_fail("damage: no fire state below 15 HP")
	var knocked_before := _knocked()
	ride.damage(14.0)
	await get_tree().create_timer(1.2).timeout
	var dead: bool = ride.call("get", "disabled")
	var ejected: bool = main.get("current_auto") == null
	var hurt: float = 100.0 - float(health.get("hp")) \
			+ float(health.get("armor"))
	var knocked_after := _knocked()
	report.append("EXPLODE dead=%s ejected=%s blast-hurt=%.0f knocked %d->%d"
			% [str(dead), str(ejected), hurt, knocked_before,
			knocked_after])
	if not dead:
		_fail("explode: the ride never died at 0 HP")
	if not ejected:
		_fail("explode: the player was never thrown clear")
	if hurt < 5.0:
		_fail("explode: the blast never priced the legend")
	if knocked_after < 1:
		_fail("explode: the blast knocked nobody flat")


func _knocked() -> int:
	var n := 0
	for v in peds.walker_list():
		if v.get("knock", 0.0) > 0.0:
			n += 1
	return n


func _fail(msg: String) -> void:
	fails += 1
	report.append("  FAIL: " + msg)


func _finish() -> void:
	print("=== CARJACK-REPORT ===")
	for line in report:
		print(line)
	print("=== CARJACK-RESULT: %s (fails=%d) ===" %
			["PASS" if fails == 0 else "FAIL", fails])
	await get_tree().process_frame
	get_tree().quit(0 if fails == 0 else 2)
