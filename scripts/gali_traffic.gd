extends Node3D
## Gali life B (issue #419) slice 2: the bazaar crawl — cycle
## rickshaws and e-rickshaws on the real gali lanes
## (osm_chandni.gd traffic_lanes), at gali speed. The galis are their
## own street net inside the traffic carve-out mask, so this fleet is
## a small node separate from the grid/ring traffic: kerbside between
## the stall rows and the shopper lanes, follow-gap discipline, a
## yield to the player on foot, and a turn-about at the gali mouths.
const OsmChandni := preload("res://scripts/osm_chandni.gd")
const MeshTools := preload("res://scripts/meshtools.gd")
const Vehicles := preload("res://scripts/vehicles.gd")

const FLEET := 8
const CYCLE_SHARE := 0.4
const ERICK_CRUISE := 2.6   ## m/s — the bazaar crawl
const CYCLE_CRUISE := 1.7
const GAP_MIN := 5.0        ## follow gap before braking
const YIELD_R := 3.4        ## brake radius around the player on foot
const TURN_S := 1.1         ## turn-about time at a gali mouth
const Y := 0.07             ## ride height over the gali surface

var _lanes: Array = []
var _vehicles: Array = []
var _player: Node3D = null
var _rng := RandomNumberGenerator.new()
var _mm: Dictionary = {}


func setup(center: Vector3) -> void:
	_lanes = OsmChandni.traffic_lanes(center)
	if _lanes.is_empty():
		return
	_rng.randomize()
	var counts := {"cycle": 0, "erick": 0}
	for _i in FLEET:
		var kind := "cycle" if _rng.randf() < CYCLE_SHARE else "erick"
		var li := _rng.randi_range(0, _lanes.size() - 1)
		var lane: Dictionary = _lanes[li]
		_vehicles.append({
			"kind": kind, "lane": li,
			"t": _rng.randf() * float(lane["len"]),
			"dir": 1 if _rng.randf() < 0.5 else -1,
			"speed": 0.0,
			"cruise": CYCLE_CRUISE if kind == "cycle" else ERICK_CRUISE,
			"turn": 0.0, "yaw0": 0.0, "yaw1": 0.0, "yaw": 0.0,
			"idx": counts[kind],
		})
		counts[kind] += 1
	for kind in counts.keys():
		if int(counts[kind]) == 0:
			continue
		var bld := MeshTools.new()
		if kind == "cycle":
			Vehicles.build_cycle_rickshaw_body(bld)
		else:
			Vehicles.build_erick_body(bld)
		var n_i := int(counts[kind])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = bld.build_mesh()
		mm.instance_count = n_i
		for _i2 in n_i:
			mm.set_instance_transform(_i2, Transform3D())
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.name = "GaliFleet_" + kind
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		_mm[kind] = mm
	print("[gali-traffic] lanes=%d fleet=%d cycle=%d erick=%d"
			% [_lanes.size(), _vehicles.size(), counts["cycle"],
			counts["erick"]])


func register_player(p: Node3D) -> void:
	_player = p


func _physics_process(delta: float) -> void:
	if _lanes.is_empty():
		return
	for v in _vehicles:
		var lane: Dictionary = _lanes[v.lane]
		var llen: float = float(lane["len"])
		if v.turn > 0.0:
			# turn-about at a gali mouth: swing the heading round in
			# place, wheels still
			v.turn = maxf(0.0, v.turn - delta)
			var k: float = 1.0 - float(v.turn) / TURN_S
			v.yaw = lerp_angle(v.yaw0, v.yaw1, k)
			v.speed = move_toward(v.speed, 0.0, 2.0 * delta)
			_place(v, lane)
			continue
		var target: float = v.cruise
		# follow gap: the nearest rig ahead on the same lane
		for o in _vehicles:
			if o.lane != v.lane:
				continue
			var gap: float = fposmod((o.t - v.t) * v.dir, llen)
			if gap > 0.05 and gap < GAP_MIN:
				target = minf(target, maxf(0.15, (gap - 3.0) * 0.5))
		# yield to the player on foot in the gali
		if _player != null:
			var at := _lane_at(lane, v.t)
			var ahead: Vector3 = at["pos"] + at["dir"] * float(v.dir) * 2.2
			if ahead.distance_to(_player.global_position) < YIELD_R:
				target = 0.0
		v.speed = move_toward(v.speed, target, 1.6 * delta)
		v.t += float(v.dir) * v.speed * delta
		if v.t <= 0.0 or v.t >= llen:
			# gali mouth: clamp, flip direction, turn about
			v.t = clampf(v.t, 0.0, llen)
			v.dir = -v.dir
			v.turn = TURN_S
			v.yaw0 = v.yaw
			v.yaw1 = v.yaw0 + PI
		else:
			var at2 := _lane_at(lane, v.t)
			var mv: Vector3 = at2["dir"] * float(v.dir)
			v.yaw = atan2(-mv.x, -mv.z)
		_place(v, lane)


## Arc-length position on a lane polyline: interpolated point and
## segment direction.
func _lane_at(lane: Dictionary, t: float) -> Dictionary:
	var pts: Array = lane["pts"]
	var cum: Array = lane["cum"]
	var i := pts.size() - 2
	while i > 0 and float(cum[i]) > t:
		i -= 1
	var c0 := float(cum[i])
	var c1 := float(cum[i + 1])
	var k := (t - c0) / maxf(c1 - c0, 0.001)
	var p0: Vector3 = pts[i]
	var p1: Vector3 = pts[i + 1]
	return {"pos": p0.lerp(p1, clampf(k, 0.0, 1.0)),
		"dir": (p1 - p0).normalized()}


func _place(v, lane: Dictionary) -> void:
	if not _mm.has(v.kind):
		return
	var at := _lane_at(lane, v.t)
	var pos: Vector3 = at["pos"]
	_mm[v.kind].set_instance_transform(v.idx,
		Transform3D(Basis(Vector3.UP, v.yaw),
			Vector3(pos.x, Y, pos.z)))
