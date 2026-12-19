extends Node
## Giver-system gate (issue #393): named givers with letter beacons and
## NPC figures, and the variety-pack-2 jobs playable end-to-end —
## the shove dare counts knockdowns to completion, the moon rally
## walks its stages, respect pays out on both. Exit 0 = PASS.

const MAIN_SCENE := preload("res://scenes/main.tscn")

var main: Node
var player: CharacterBody3D
var missions: Node
var peds: Node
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
	await get_tree().create_timer(2.0).timeout
	player = main.get("player")
	missions = main.get("_missions")
	peds = main.get("_peds")
	if player == null or missions == null:
		_fail("setup: mission systems missing")
		_finish()
		return
	await _leg_givers()
	await _leg_shove_dare()
	await _leg_moon_rally()
	_finish()


func _def(id: String) -> Dictionary:
	for def in missions.get("_defs"):
		if String(def["id"]) == id:
			return def
	return {}


func _leg_givers() -> void:
	## Every giver marker carries a person and a letter beacon.
	var givers: Dictionary = missions.get("_givers")
	var with_npc := 0
	var with_letter := 0
	for id in givers:
		var g: Dictionary = givers[id]
		if g.has("npc") and g["npc"] != null:
			with_npc += 1
		if g.has("letter") and g["letter"] != null \
				and String((g["letter"] as Label3D).text).length() == 1:
			with_letter += 1
	report.append("GIVERS %d markers, %d with NPC, %d with letter beacon"
			% [givers.size(), with_npc, with_letter])
	if with_npc < 3:
		_fail("givers: fewer than 3 named giver NPCs on the street")
	if with_letter < 3:
		_fail("givers: fewer than 3 letter beacons")


func _leg_shove_dare() -> void:
	var def := _def("shove_dare")
	if def.is_empty():
		_fail("shove dare: def missing from the pack")
		return
	missions.call("_start_mission", def)
	await get_tree().create_timer(0.3).timeout
	var respect0: int = missions.get("respect")
	var cash0: int = missions.get("cash")
	# Feed the counter the way the street does: batches of knockdowns.
	missions.call("note_knock", 4)
	await get_tree().create_timer(0.2).timeout
	missions.call("note_knock", 3)
	await get_tree().create_timer(0.5).timeout
	var respect1: int = missions.get("respect")
	var cash1: int = missions.get("cash")
	report.append("SHOVE-DARE respect %d->%d cash %d->%d"
			% [respect0, respect1, cash0, cash1])
	if not (missions.get("_active") as Dictionary).is_empty():
		_fail("shove dare: 7 knockdowns did not complete a count-6 job")
	if respect1 <= respect0:
		_fail("shove dare: no respect paid")
	if cash1 <= cash0:
		_fail("shove dare: no reward paid")


func _leg_moon_rally() -> void:
	var def := _def("moon_rally")
	if def.is_empty():
		_fail("moon rally: def missing from the pack")
		return
	missions.call("_start_mission", def)
	await get_tree().create_timer(0.3).timeout
	var respect0: int = missions.get("respect")
	# Walk the five stages the honest way: stand on each stop.
	var objs: Array = def["objs"]
	for i in range(objs.size()):
		var obj: Dictionary = objs[i]
		player.global_position = Vector3(
				float(obj["pos"].x), 1.0, float(obj["pos"].z))
		player.velocity = Vector3.ZERO
		# Two ticks of settle so the proximity check lands.
		for k in 12:
			await get_tree().physics_frame
	var respect1: int = missions.get("respect")
	report.append("MOON-RALLY respect %d->%d" % [respect0, respect1])
	if not (missions.get("_active") as Dictionary).is_empty():
		_fail("moon rally: the five stops did not complete the job")
	if respect1 <= respect0:
		_fail("moon rally: no respect paid")


func _fail(msg: String) -> void:
	fails += 1
	report.append("  FAIL: " + msg)


func _finish() -> void:
	print("=== GIVERS-REPORT ===")
	for line in report:
		print(line)
	print("=== GIVERS-RESULT: %s (fails=%d) ===" %
			["PASS" if fails == 0 else "FAIL", fails])
	await get_tree().process_frame
	get_tree().quit(0 if fails == 0 else 2)
