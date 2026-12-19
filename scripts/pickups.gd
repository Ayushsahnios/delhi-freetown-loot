extends Node3D
## Street pickups (issue #388): health kits, armor vests and ammo crates
## scattered near landmarks — the ammo economy and the vest source.
## Procedural meshes, bob + spin, 1.7 m grab radius, respawn after 90 s.
## Session-only (fresh economy each boot, like the debut wallet).

signal granted(kind: String, amount: int)

const RESPAWN := 90.0
const GRAB_R := 1.7
const PICKUP_Y := 0.75

const KINDS := {
	"health": {"amount": 35, "color": Color(0.9, 0.92, 0.95)},
	"armor": {"amount": 50, "color": Color(0.3, 0.5, 0.9)},
	"pistol": {"amount": 12, "color": Color(0.75, 0.7, 0.35)},
	"smg": {"amount": 40, "color": Color(0.55, 0.6, 0.4)},
}

var _player: CharacterBody3D = null
var _toast: Callable = Callable()
var _items: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func setup(player: CharacterBody3D, landmarks: Array,
		spots: Array, toast: Callable) -> void:
	_player = player
	_toast = toast
	for i in range(spots.size()):
		var kind := String(spots[i]["kind"])
		if not KINDS.has(kind):
			continue
		var node := _build_mesh(kind)
		add_child(node)
		# global_position needs the tree — set it after add_child (the
		# engine ERROR this caused polluted every check-scene log since
		# #388 landed).
		node.global_position = Vector3(
				float(spots[i]["pos"].x), PICKUP_Y, float(spots[i]["pos"].z))
		_items.append({"kind": kind, "node": node, "cd": 0.0,
				"base": Vector2(float(spots[i]["pos"].x),
						float(spots[i]["pos"].z)),
				"phase": _rng.randf() * TAU})
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	for it in _items:
		var node: Node3D = it["node"]
		if it["cd"] > 0.0:
			it["cd"] = maxf(float(it["cd"]) - delta, 0.0)
			if float(it["cd"]) <= 0.0:
				node.visible = true
			continue
		var phase: float = float(it["phase"]) + get_physics_process_delta_time() * 1.0
		it["phase"] = phase
		node.position.y = PICKUP_Y + 0.12 + 0.08 * sin(phase * 2.4)
		node.rotation.y += delta * 1.6
		var d := Vector2(node.global_position.x - _player.global_position.x,
				node.global_position.z - _player.global_position.z).length()
		if d < GRAB_R and _player.visible:
			_grab(it)


func _grab(it: Dictionary) -> void:
	var kind := String(it["kind"])
	var amount: int = int(KINDS[kind]["amount"])
	it["cd"] = RESPAWN
	(it["node"] as Node3D).visible = false
	granted.emit(kind, amount)
	if _toast.is_valid():
		var labels := {
				"health": "FIRST-AID KIT +35 HP",
				"armor": "ARMOR VEST +50",
				"pistol": "PISTOL ROUNDS +12",
				"smg": "SMG ROUNDS +40"}
		_toast.call("PICKED UP · " + String(labels.get(kind, kind)))


func _build_mesh(kind: String) -> Node3D:
	## One glance reads the pickup: white kit with a red cross, a blue
	## vest slab, an olive crate with brass tips. All procedural.
	var root := Node3D.new()
	var col: Color = KINDS[kind]["color"]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.6
	if kind == "health" or kind == "armor":
		var box := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.42, 0.3, 0.42) if kind == "health" \
				else Vector3(0.46, 0.42, 0.22)
		box.mesh = bm
		box.material_override = mat
		root.add_child(box)
		if kind == "health":
			var cross := MeshInstance3D.new()
			var cm := BoxMesh.new()
			cm.size = Vector3(0.26, 0.02, 0.08)
			cross.mesh = cm
			cross.position = Vector3(0.0, 0.16, 0.0)
			var red := StandardMaterial3D.new()
			red.albedo_color = Color(0.85, 0.1, 0.1)
			cross.material_override = red
			root.add_child(cross)
			var cross2 := cross.duplicate()
			cross2.scale = Vector3(1.0, 1.0, 2.6)
			root.add_child(cross2)
	else:
		var crate := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.5, 0.3, 0.32)
		crate.mesh = bm
		crate.material_override = mat
		root.add_child(crate)
		var tips := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.03
		tm.bottom_radius = 0.03
		tm.height = 0.16
		tips.mesh = tm
		tips.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		tips.position = Vector3(0.0, 0.22, 0.0)
		var brass := StandardMaterial3D.new()
		brass.albedo_color = Color(0.8, 0.65, 0.25)
		brass.metallic = 0.7
		tips.material_override = brass
		root.add_child(tips)
	# Soft halo so they read at distance at night.
	var halo := OmniLight3D.new()
	halo.light_color = col
	halo.omni_range = 3.0
	halo.light_energy = 0.7
	root.add_child(halo)
	return root
