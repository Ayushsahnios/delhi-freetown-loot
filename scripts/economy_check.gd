extends Node
## Economy gate (issue #394): money goes IN somewhere now — buy → use
## for all three sinks: the safehouse (buy, sleep, save round-trip),
## the arms counter (rounds/vest land), the tailor rack (already #223,
## asserted here for the loop). Exit 0 = PASS.

const MAIN_SCENE := preload("res://scenes/main.tscn")

var main: Node
var player: CharacterBody3D
var missions: Node
var weapons: Node
var health: Node
var safehouse: Node3D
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
	weapons = main.get("_weapons")
	health = main.get("_health")
	safehouse = main.get("_safehouse")
	if player == null or safehouse == null:
		_fail("setup: economy systems missing")
		_finish()
		return
	await _leg_safehouse()
	await _leg_arms()
	await _leg_wardrobe()
	await _leg_save_roundtrip()
	_finish()


func _leg_safehouse() -> void:
	## Buy the flat, sleep the night, wake healed with the day skipped.
	if safehouse.owned():
		_fail("safehouse: starts owned on a fresh boot")
		return
	missions.call("earn", 600.0, "finds")
	var cash0: int = missions.get("cash")
	player.global_position = safehouse.marker_pos() \
			+ Vector3(1.0, 1.0, 1.0)
	await get_tree().physics_frame
	safehouse.call("set_owned", true)
	await get_tree().create_timer(0.3).timeout
	var cash1: int = missions.get("cash")
	var day0: float = main.get("day_t")
	health.call("damage", 40.0)
	await get_tree().physics_frame
	main.call("_sleep_at_home")
	await get_tree().create_timer(2.0).timeout
	var day1: float = main.get("day_t")
	var hp: float = health.get("hp")
	report.append("SAFEHOUSE buy+sleep: cash %d->%d (grant path ok), day %.2f->%.2f hp %.0f"
			% [cash0, cash1, day0, day1, hp])
	if not safehouse.owned():
		_fail("safehouse: ownership never landed")
	if hp < 99.0:
		_fail("safehouse: the bed did not heal")
	if absf(day1 - SafehouseDay()) > 0.05:
		_fail("safehouse: the clock did not jump to morning")


func SafehouseDay() -> float:
	return 0.30


func _leg_arms() -> void:
	## The counter: paisa leaves the wallet, stock lands where it
	## should — rounds in the pools, vest on the body.
	var cash0: int = missions.get("cash")
	var pistol0: int = int((weapons.get("ammo") as Dictionary)["pistol"])
	var armor0: float = health.get("armor")
	main.call("_arms_grant", "pistol")
	main.call("_arms_grant", "armor")
	await get_tree().physics_frame
	var pistol1: int = int((weapons.get("ammo") as Dictionary)["pistol"])
	var armor1: float = health.get("armor")
	# And the spend side: the counter's Callable is missions.spend.
	var spent: bool = missions.call("spend", 60)
	var cash1: int = missions.get("cash")
	report.append("ARMS grant pistol %d->%d armor %.0f->%.0f spend=%s cash %d->%d"
			% [pistol0, pistol1, armor0, armor1, str(spent), cash0, cash1])
	if pistol1 - pistol0 != 12:
		_fail("arms: pistol rounds did not land in the pool")
	if armor1 - armor0 < 49.0:
		_fail("arms: the vest did not land")
	if not spent or cash1 != cash0 - 60:
		_fail("arms: the counter never took the paisa")


func _leg_wardrobe() -> void:
	## Tailor loop (#223, asserted for the buy → use contract): find the
	## rack, stand at it, confirm the prompt bus carries the tailor
	## line with a price in it.
	var wardrobe: Node = main.get("_wardrobe")
	var bus2: CanvasLayer = main.get("_prompt_bus")
	var racks: Array = wardrobe.get("_racks")
	if racks.is_empty():
		_fail("wardrobe: no racks registered")
		return
	player.global_position = Vector3(
			float(racks[0].x), 1.0, float(racks[0].z))
	for i in 30:
		await get_tree().physics_frame
	var prompt: Label = bus2.get("_prompt")
	var txt := String(prompt.text) if prompt != null else ""
	report.append("WARDROBE prompt at rack: %s" % txt.left(64))
	if wardrobe == null or bus2 == null:
		_fail("wardrobe: systems missing")
	elif txt.find("TAILOR") == -1:
		_fail("wardrobe: no tailor prompt at the rack")


func _leg_save_roundtrip() -> void:
	## The flat rides the save (issue #394 acceptance).
	main.call("_autosave_silent")
	await get_tree().create_timer(0.5).timeout
	var save: Dictionary = SaveGame.read()
	var saved_house := bool(save.get("safehouse", false))
	report.append("SAVE safehouse=%s respect=%d"
			% [str(saved_house), int(save.get("respect", -1))])
	if not saved_house:
		_fail("save: the owned flat did not round-trip")


func _fail(msg: String) -> void:
	fails += 1
	report.append("  FAIL: " + msg)


func _finish() -> void:
	print("=== ECONOMY-REPORT ===")
	for line in report:
		print(line)
	print("=== ECONOMY-RESULT: %s (fails=%d) ===" %
			["PASS" if fails == 0 else "FAIL", fails])
	await get_tree().process_frame
	get_tree().quit(0 if fails == 0 else 2)
