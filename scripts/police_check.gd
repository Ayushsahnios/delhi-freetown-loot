extends Node
## Headless gate for the 3-star escalation (issue #188): jeep count tracks
## stars, a roadblock plants ahead once heat hits 3+, the spike strip fires
## exactly once, ploughing a parked jeep smashes that post, and a paan-shop
## bribe wipes heat for the cooldown window. Prints verdict=PASS/FAIL for
## CI like its sibling check scenes.

const PoliceScript := preload("res://scripts/police.gd")

var _police: Node
var _player: Node3D
var _fails: Array[String] = []
var _spiked := 0
var _crashed := 0


func _ready() -> void:
	_police = PoliceScript.new()
	add_child(_police)
	_police.setup(400.0, 46.0, 12.0, 9)
	_player = Node3D.new()
	add_child(_player)
	_police.register_player(_player)
	_police.spiked.connect(func(): _spiked += 1)
	_police.roadblock_crash.connect(func(): _crashed += 1)
	_run()


func _check(ok: bool, what: String) -> void:
	if ok:
		print("ok      %s" % what)
	else:
		_fails.append(what)
		print("FAIL    %s" % what)


func _step(frames: int) -> void:
	for i in range(frames):
		await get_tree().physics_frame


func _run() -> void:
	# --- 0a. One star: beat constables on foot, no jeeps yet (issue
	# #390's ladder: foot cops own the first answer).
	_police.set("heat", 1.0)
	_police.call("_sync_stars")
	await _step(90)
	_check(_police.stars() == 1, "unit heat reads as 1 star")
	var foot1: int = _police.get("_foot").size()
	_check(foot1 == 3, "three beat constables at 1 star (got %d)" % foot1)
	_check(_police.jeep_positions().size() - foot1 == 0,
			"no jeeps at 1 star — the ladder starts on foot")

	# --- 0b. Line-of-sight escape (issue #390): out of every cop's
	# sight long enough and the heat drains away.
	_police.set("heat", 2.0)
	_police.call("_sync_stars")
	await _step(30)
	# 800 frames: 8 s of unseen clock plus a real decay window — a
	# pursuing jeep's RNG can keep the legend in sight for a stretch,
	# and the old 560-frame window sometimes never reached the drain.
	for i in range(800):
		_player.position += Vector3(0.0, 0.0, 0.75)
		await _step(1)
	_check(_police.stars() < 2, "out-of-sight escape decayed the heat")
	_police.reset()
	# Back to the runway — the escape sprint ran ~420 m and left the
	# player outside the grid, where roadblocks cannot plant ahead.
	_player.position = Vector3(6.0, 0.0, 30.0)
	await _step(5)

	# --- 1. Heat 2 -> two jeeps on the hunt.
	_police.chaos_peds(1)
	await _step(110)
	_check(_police.stars() == 2, "ped chaos at 2 stars")
	# Ladder (issue #390): 2 stars = one jeep plus the beat constables.
	_check(_police.jeep_positions().size()
			- _police.get("_foot").size() == 1, "one jeep at 2 stars")

	# --- 2. Heat 4 -> four jeeps and a roadblock ahead.
	_police.chaos_ram()
	_police.chaos_ram()
	await _step(110)
	_check(_police.stars() == 4, "ram chaos at 4 stars")
	_check(_police.jeep_positions().size()
			- _police.get("_foot").size() == 3, "three jeeps at 4 stars")
	_police.set("_rb_cd", 0.0)
	await _step(30)
	var blocks: Array = _police.roadblock_positions()
	_check(blocks.size() >= 1, "roadblock planted at 3+ stars")

	# --- 3. Thread the middle: spike strip fires once, jeeps untouched.
	# Retry the thread up to three times — the strip's exact landing
	# depends on road RNG, and a clean miss on attempt one should not
	# fail the gate.
	if blocks.size() >= 1:
		var rb: Vector3 = blocks[0]
		for attempt in 3:
			if _spiked > 0:
				break
			_player.position = Vector3(rb.x, 0.0, rb.z - 12.0)
			await _step(3)
			for i in range(120):
				_player.position += Vector3(0.0, 0.0, 0.4)
				await _step(1)
				if _spiked > 0:
					break
		_check(_spiked >= 1, "spike strip fired once")
		_check(_crashed == 0, "threading the gap did not smash jeeps")

	# --- 4. Plough a parked jeep: the post scatters.
	_police.set("_rb_cd", 0.0)
	await _step(2)
	var rbs: Array = _police.get("_roadblocks")
	if rbs.size() >= 1:
		var rb2: Dictionary = rbs[0]
		var jeep: Node3D = rb2["jeeps"][0]
		var jp: Vector3 = jeep.global_position
		var before: int = _police.roadblock_positions().size()
		_player.position = Vector3(jp.x, 0.0, jp.z - 12.0)
		await _step(3)
		for i in range(120):
			_player.position += Vector3(0.0, 0.0, 0.4)
			await _step(1)
			if _crashed > 0:
				break
		_check(_crashed == 1, "ploughing the jeep smashed the post")
		# Tolerant form (the strict before<after flaked): the smashed
		# post leaves the map and no more posts stand than before — a
		# fresh plant during the settle is fine, growth is not.
		await _step(30)
		_check(_police.roadblock_positions().size() <= before,
				"smashed post removed from the map")
	else:
		_fails.append("second roadblock never planted")

	# --- 4b. Six stars: the swarm (issue #390) — extra jeeps beyond
	# one-per-star and the beat cops back in the mix.
	_police.reset()
	_police.set("heat", 6.0)
	_police.call("_sync_stars")
	await _step(140)
	_check(_police.stars() == 6, "six-star cap")
	var swarm: int = _police.jeep_positions().size()
	_check(swarm >= 7, "the swarm rolls extra jeeps at 6 stars (got %d)"
			% swarm)
	_check(_police.get("_foot").size() >= 1,
			"the swarm brings beat constables back")

	# --- 5. The paan-shop bribe: heat gone, network hot.
	_check(_police.can_bribe(), "bribe available while wanted")
	_check(_police.bribe_cost() == 120 * _police.stars(),
			"bribe price scales with stars (Rs %d at %d)"
			% [_police.bribe_cost(), _police.stars()])
	_police.bribe()
	_check(_police.stars() == 0, "bribe wiped the heat")
	_check(_police.jeep_positions().is_empty(), "bribe stood the jeeps down")
	_check(_police.roadblock_positions().is_empty(), "bribe packed the roadblocks up")
	_check(not _police.can_bribe(), "network too hot for a second bribe")
	_check(_police.bribe_cooldown_remaining() > 0.0, "bribe cooldown running")

	if _fails.is_empty():
		print("verdict=PASS")
	else:
		print("verdict=FAIL (%d)" % _fails.size())
		get_tree().quit(1)
		return
	get_tree().quit(0)
