extends Node3D
## Arms dealer (issue #394): the back-alley counter by the paan shops.
## Rounds and vests at street prices, paid from the mission wallet —
## the money sink the #388 pools needed. The dealer is a stylized
## figure like the mission givers; the stock rides the prompt bus.

const PRICES := {
	"pistol": 60,
	"smg": 150,
	"armor": 200,
}
const REACH := 5.0

var _pos := Vector3.ZERO
var _bus: CanvasLayer = null
var _spend: Callable = Callable()
var _grant: Callable = Callable()
var _toast: Callable = Callable()


func setup(pos: Vector3, bus: CanvasLayer, spend: Callable,
		grant: Callable, toast: Callable) -> void:
	_pos = pos
	_bus = bus
	_spend = spend
	_grant = grant
	_toast = toast
	position = pos
	_build_dealer()


func _build_dealer() -> void:
	## Stylized figure in a leather-brown jacket, facing the alley.
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.24, 0.18)
	var body := MeshInstance3D.new()
	var bm := CapsuleMesh.new()
	bm.radius = 0.23
	bm.height = 1.2
	body.mesh = bm
	body.position = Vector3(0.0, 0.95, 0.0)
	body.material_override = mat
	add_child(body)
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.16
	hm.height = 0.32
	head.mesh = hm
	head.position = Vector3(0.0, 1.62, 0.0)
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(0.66, 0.52, 0.4)
	head.material_override = hmat
	add_child(head)
	var crate := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.1, 0.65, 0.6)
	crate.mesh = cm
	crate.position = Vector3(0.0, 0.33, 1.0)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.42, 0.36, 0.24)
	crate.material_override = cmat
	add_child(crate)


## Driven by main each frame with the live player position.
func tick(player_pos: Vector3) -> void:
	if _bus == null:
		return
	var near := Vector2(player_pos.x - _pos.x,
			player_pos.z - _pos.z).length() < REACH
	if not near:
		if _bus.has_method("retract"):
			_bus.retract("arms")
		return
	if _bus.has_method("post"):
		_bus.post("arms",
				"ARMS COUNTER · [U] pistol rds Rs %d · [I] SMG rds Rs %d · [O] vest Rs %d"
				% [PRICES["pistol"], PRICES["smg"], PRICES["armor"]], 22)
	for pair in [["shop_buy_1", "pistol"], ["shop_buy_2", "smg"],
			["shop_buy_3", "armor"]]:
		if Input.is_action_just_pressed(String(pair[0])):
			_buy(String(pair[1]))


func _buy(kind: String) -> void:
	var price: int = PRICES[kind]
	if _spend.is_valid() and _spend.call(price):
		if _grant.is_valid():
			_grant.call(kind)
		if _toast.is_valid():
			var labels := {
					"pistol": "PISTOL ROUNDS +12",
					"smg": "SMG ROUNDS +40",
					"armor": "ARMOR VEST +50"}
			_toast.call("BOUGHT · " + String(labels.get(kind, kind)))
	elif _toast.is_valid():
		_toast.call("Not enough paisa — Rs %d needed" % price)
