extends Node3D
## Buyable safehouse (issue #394): a flat above the mall-road shops.
## Buy once (Rs 500), own forever (rides the save) — then the door is a
## sleep point: skip to morning, heal up, checkpoint the run. The
## minimap carries a gold house marker once it's yours.

const PRICE := 500
const MORNING := 0.30  ## day_t — the chai-cart hour
const REACH := 6.0

signal bought

var _owned := false
var _pos := Vector3.ZERO
var _bus: CanvasLayer = null
var _spend: Callable = Callable()
var _sleep: Callable = Callable()
var _toast: Callable = Callable()


func setup(pos: Vector3, bus: CanvasLayer, spend: Callable,
		sleep_cb: Callable, toast: Callable) -> void:
	_pos = pos
	_bus = bus
	_spend = spend
	_sleep = sleep_cb
	_toast = toast
	position = pos
	_refresh_marker()


func owned() -> bool:
	return _owned


func restore_owned(v: bool) -> void:
	_owned = v
	_refresh_marker()


func marker_pos() -> Vector3:
	return _pos


func set_owned(v: bool) -> void:
	if _owned == v:
		return
	_owned = v
	_refresh_marker()
	if v:
		bought.emit()


## Driven by main each frame with the live player position.
func tick(player_pos: Vector3, can_sleep: bool) -> void:
	if _bus == null:
		return
	var near := Vector2(player_pos.x - _pos.x,
			player_pos.z - _pos.z).length() < REACH
	if not near:
		if _bus.has_method("retract"):
			_bus.retract("safehouse")
		return
	if not _owned:
		if _bus.has_method("post"):
			_bus.post("safehouse", "FLAT TO LET · Rs %d · [U] buy the keys"
					% PRICE, 18)
		if Input.is_action_just_pressed("shop_buy_1"):
			if _spend.is_valid() and _spend.call(PRICE):
				set_owned(true)
				if _toast.is_valid():
					_toast.call("SAFEHOUSE YOURS · sleep at the door — [U]")
			elif _toast.is_valid():
				_toast.call("Not enough paisa — Rs %d needed" % PRICE)
	else:
		if _bus.has_method("post"):
			_bus.post("safehouse",
					"HOME · [U] sleep to morning · F9 saves anywhere", 18)
		if can_sleep and Input.is_action_just_pressed("shop_buy_1"):
			if _sleep.is_valid():
				_sleep.call("sleep")


func _refresh_marker() -> void:
	## Door lintel + a front-gable house silhouette above it — gold when
	## owned, slate when to-let.
	for c in get_children():
		c.queue_free()
	var col := Color(1.0, 0.85, 0.2) if _owned else Color(0.55, 0.6, 0.68)
	var lintel := _mi(BoxMesh.new(), col, Vector3.ZERO)
	(lintel.mesh as BoxMesh).size = Vector3(2.4, 0.35, 0.5)
	lintel.position = Vector3(0.0, 2.6, 0.0)
	add_child(lintel)
	var house := Node3D.new()
	var body := _mi(BoxMesh.new(), col, Vector3(0.0, -0.45, 0.0))
	(body.mesh as BoxMesh).size = Vector3(1.0, 0.62, 0.08)
	house.add_child(body)
	var roof := _mi(PrismMesh.new(), col, Vector3.ZERO)
	(roof.mesh as PrismMesh).size = Vector3(1.1, 0.4, 0.1)
	house.add_child(roof)
	house.position = Vector3(0.0, 4.6, 0.0)
	add_child(house)


func _mi(mesh: Mesh, col: Color, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 0.8
	mi.material_override = mat
	mi.position = at
	return mi
