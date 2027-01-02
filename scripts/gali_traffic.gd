extends Node3D
## Gali life B (issue #419) slice 2: the bazaar crawl — cycle
## rickshaws and e-rickshaws on the real gali lanes
## (osm_chandni.gd traffic_lanes), at gali speed. The galis are their
## own street net inside the traffic carve-out mask, so this fleet is
## a small node separate from the grid/ring traffic: kerbside between
## the stall rows and the shopper lanes, follow-gap discipline, a
## yield to the player on foot, and a turn-about at the gali mouths.
## Sprint #430 slice 15 (gate 4, issue #459): the crawl weaves —
## per-rig mixed cruise speeds, a standing lateral stagger per file,
## and a slide-past overtake instead of queueing behind a slower
## leader, counted in the capture read-back.
const OsmChandni := preload("res://scripts/osm_chandni.gd")
const MeshTools := preload("res://scripts/meshtools.gd")
const Vehicles := preload("res://scripts/vehicles.gd")

const FLEET := 16
const CYCLE_SHARE := 0.4
const RESEED_R := 55.0      ## rigs farther than this from the player re-seed nearby (#419)
const RESEED_BIAS := 22.0   ## arc scatter around the player's projection on re-seed
const ERICK_CRUISE := 2.6   ## m/s — the bazaar crawl
const CYCLE_CRUISE := 1.7
const GAP_MIN := 5.0        ## follow gap before braking
const YIELD_R := 3.4        ## brake radius around the player on foot
const TURN_S := 1.1         ## turn-about time at a gali mouth
const Y := 0.07             ## ride height over the gali surface
const CRUISE_JITTER := 0.35 ## per-rig cruise spread (m/s) — mixed speeds, issue #459
const LAT_STAGGER := 0.30   ## standing lateral offset from the lane file (m)
const PASS_SLIDE := 1.25    ## lateral slide depth when overtaking (m)
const LAT_SPEED := 0.55     ## lateral slide rate (m/s)
const CENTER_MARGIN := 0.8  ## rig center stays this clear of the way centerline
const KERB_SLACK := 0.4     ## max stagger past the lane offset toward the kerb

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
	# Weave file bounds per lane (issue #459): lateral play inside the
	# roadway — a stagger's worth toward the kerb, down to the
	# centerline margin on the other side (the roomy side).
	for l in _lanes:
		var side: float = float(l.get("side", 1.0))
		var off: float = float(l.get("off", 2.1))
		var in_max: float = maxf(minf(off - CENTER_MARGIN, 1.4), 0.4)
		l["lat_lo"] = -in_max if side > 0.0 else -KERB_SLACK
		l["lat_hi"] = KERB_SLACK if side > 0.0 else in_max
		l["in_dir"] = -side
	var counts := {"cycle": 0, "erick": 0}
	# #419 closeout — seed rigs by arc weight, not per-lane uniform:
	# the long bazaar streets carry proportionally more of the crawl
	# than a short gali mouth; that is the real distribution.
	var total_arc := 0.0
	for lane0 in _lanes:
		total_arc += float(lane0["len"])
	for _i in FLEET:
		var kind := "cycle" if _rng.randf() < CYCLE_SHARE else "erick"
		var li := 0
		var roll := _rng.randf() * total_arc
		var acc := 0.0
		for l in _lanes.size():
			acc += float(_lanes[l]["len"])
			if roll <= acc:
				li = l
				break
		var lane: Dictionary = _lanes[li]
		# Mixed speeds (issue #459): per-rig cruise jitter so a faster
		# rig genuinely closes on a slower one and the weave fires.
		var cruise_base: float = CYCLE_CRUISE if kind == "cycle" else ERICK_CRUISE
		var lat0 := clampf(_rng.randf_range(-LAT_STAGGER, LAT_STAGGER),
				float(lane["lat_lo"]), float(lane["lat_hi"]))
		_vehicles.append({
			"kind": kind, "lane": li,
			"t": _rng.randf() * float(lane["len"]),
			"dir": 1 if _rng.randf() < 0.5 else -1,
			"speed": 0.0,
			"cruise": cruise_base + _rng.randf_range(-CRUISE_JITTER, CRUISE_JITTER),
			"turn": 0.0, "yaw0": 0.0, "yaw1": 0.0, "yaw": 0.0,
			"idx": counts[kind],
			"lat": lat0, "lat0": lat0, "lat_t": lat0,
			"passing": false, "ot": 0,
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


func near_bells(pos: Vector3, radius: float, max_n: int = 2) -> Array[Dictionary]:
	## Live cycle-rickshaw positions within radius of pos, nearest first,
	## as {pos, kind} pairs — the reactive bell bed samples this (issue
	## #445) so a cycle weaving past the shopper rings its ting-ting.
	var out: Array[Dictionary] = []
	var best: Array[float] = []
	for v in _vehicles:
		if v.kind != "cycle":
			continue
		var atb: Dictionary = _lane_at(_lanes[v.lane], v.t)
		var rb := Vector3(-float(atb["dir"].z), 0.0, float(atb["dir"].x))
		var p: Vector3 = atb["pos"] + rb * float(v.lat)
		var d := pos.distance_to(p)
		if d > radius:
			continue
		var idx := out.size()
		while idx > 0 and best[idx - 1] > d:
			idx -= 1
		out.insert(idx, {"pos": p, "kind": "cycle"})
		best.insert(idx, d)
		if out.size() > max_n:
			out.pop_back()
			best.pop_back()
	return out


## Weave read-back (issue #459, gate 4 of the reference board): the
## crawl's overtakes and side-by-side moments counted, not asserted —
## the capture diagnostics print this beside the crowd read-back.
func weave_report() -> Dictionary:
	var ot := 0
	var passing := 0
	var lo := INF
	var hi := -INF
	var sb := 0
	for v in _vehicles:
		ot += int(v.ot)
		if v.passing:
			passing += 1
		lo = minf(lo, float(v.lat))
		hi = maxf(hi, float(v.lat))
	for i in range(_vehicles.size()):
		for j in range(i + 1, _vehicles.size()):
			var a = _vehicles[i]
			var b = _vehicles[j]
			if a.lane != b.lane:
				continue
			var llen: float = float(_lanes[a.lane]["len"])
			var g: float = absf(fposmod(a.t - b.t, llen))
			g = minf(g, llen - g)
			if g < 3.0 and absf(float(a.lat) - float(b.lat)) > 0.35:
				sb += 1
	return {"overtakes": ot, "passing": passing, "side_by_side": sb,
			"lat_lo": lo, "lat_hi": hi}


func _physics_process(delta: float) -> void:
	if _lanes.is_empty():
		return
	# #419 closeout — one scan per frame: the lane nearest the player,
	# or empty when they are beyond RESEED_R of the whole network (no
	# re-seeds then; the crawl keeps running where it is, like the
	# sleeping crowd squads).
	var near_lane: Dictionary = _nearest_lane_to_player()
	for v in _vehicles:
		var lane: Dictionary = _lanes[v.lane]
		var llen: float = float(lane["len"])
		# Bazaar traffic streams around the shopper: a rig past RESEED_R
		# from the player re-seeds on the nearest lane, arc scattered
		# ±RESEED_BIAS — the crawl reads dense where the player stands
		# instead of the fleet smeared across the district window.
		if not near_lane.is_empty():
			var at0: Dictionary = _lane_at(lane, v.t)
			var pv: Vector3 = _player.global_position
			if Vector2(at0["pos"].x - pv.x,
					at0["pos"].z - pv.z).length() > RESEED_R:
				_reseed_near_player(v, near_lane)
				continue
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
		# follow gap: the nearest rig ahead on the same lane (issue
		# #459: track the leader itself — its gap AND its speed, so a
		# closing faster rig can decide to thread past)
		var lead_gap := INF
		var lead_speed := 0.0
		for o in _vehicles:
			if o.lane != v.lane:
				continue
			var gap: float = fposmod((o.t - v.t) * v.dir, llen)
			if gap > 0.05 and gap < GAP_MIN and gap < lead_gap:
				lead_gap = gap
				lead_speed = o.speed
		# Weave (issue #459, gate 4): a rig closing on a slower leader
		# does not queue — it slides laterally, threads past at gali
		# pace, then settles back into its file.
		if not v.passing and lead_gap < GAP_MIN \
				and lead_speed < v.cruise - 0.2:
			v.passing = true
			v.ot += 1
			v.lat_t = clampf(float(v.lat0) + float(lane["in_dir"]) * PASS_SLIDE,
					float(lane["lat_lo"]), float(lane["lat_hi"]))
		if v.passing and lead_gap > GAP_MIN + 2.0:
			v.passing = false
			v.lat_t = v.lat0
		if v.passing:
			target = minf(target, maxf(lead_speed + 0.55, 0.6))
		elif lead_gap < GAP_MIN:
			target = minf(target, maxf(0.15, (lead_gap - 3.0) * 0.5))
		# lateral file position: slide toward the pass target
		var lat_prev: float = float(v.lat)
		v.lat = move_toward(float(v.lat), float(v.lat_t),
				LAT_SPEED * delta)
		var lat_rate := (float(v.lat) - lat_prev) / maxf(delta, 0.001)
		# yield to the player on foot in the gali
		if _player != null:
			var at := _lane_at(lane, v.t)
			var right := Vector3(-float(at["dir"].z), 0.0,
					float(at["dir"].x))
			var ahead: Vector3 = at["pos"] + right * float(v.lat) \
					+ at["dir"] * float(v.dir) * 2.2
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
			var right2 := Vector3(-float(at2["dir"].z), 0.0,
					float(at2["dir"].x))
			# heading = travel + lateral slide: a rig mid-pass angles
			# into the gap it is threading
			var vel: Vector3 = at2["dir"] * (float(v.dir) * v.speed) \
					+ right2 * lat_rate
			if vel.length() > 0.05:
				v.yaw = atan2(-vel.x, -vel.z)
		_place(v, lane)


## Arc-length position on a lane polyline: interpolated point and
## segment direction.
func _nearest_lane_to_player() -> Dictionary:
	## Lane whose polyline passes nearest the player, with the arc
	## projection onto it; empty when the player is farther than
	## RESEED_R from the whole network (issue #419 closeout).
	if _player == null or _lanes.is_empty():
		return {}
	var pp := Vector2(_player.global_position.x,
			_player.global_position.z)
	var out := {}
	var bestd := INF
	for l in _lanes.size():
		var proj: Dictionary = _proj_arc(_lanes[l], pp)
		if float(proj["d"]) < bestd:
			bestd = float(proj["d"])
			out = {"li": l, "t": float(proj["t"])}
	if bestd > RESEED_R:
		return {}
	return out


func _reseed_near_player(v, near: Dictionary) -> void:
	## Player-proximity recycle (#419 closeout): re-seed the rig on the
	## lane nearest the player, arc scattered ±RESEED_BIAS around their
	## projection, crawling up from a stop — the same pattern the crowd
	## squads use, so the bazaar traffic peaks around the shopper.
	v.lane = int(near["li"])
	var llen: float = float(_lanes[v.lane]["len"])
	v.t = clampf(float(near["t"]) + _rng.randf_range(-1.0, 1.0)
			* RESEED_BIAS, 1.0, maxf(llen - 1.0, 1.0))
	v.dir = 1 if _rng.randf() < 0.5 else -1
	v.speed = 0.0
	v.turn = 0.0
	# weave state re-seats on the new file (issue #459)
	v.passing = false
	var nl: Dictionary = _lanes[v.lane]
	v.lat0 = clampf(float(v.lat0), float(nl["lat_lo"]), float(nl["lat_hi"]))
	v.lat = v.lat0
	v.lat_t = v.lat0
	var at: Dictionary = _lane_at(_lanes[v.lane], v.t)
	var mv: Vector3 = at["dir"] * float(v.dir)
	v.yaw = atan2(-mv.x, -mv.z)
	_place(v, _lanes[v.lane])


static func _proj_arc(lane: Dictionary, p: Vector2) -> Dictionary:
	## Nearest point on a lane polyline to the flat position p:
	## {"t": arc length, "d": flat distance}.
	var pts: Array = lane["pts"]
	var cum: Array = lane["cum"]
	var best := {"t": 0.0, "d": INF}
	for i in range(pts.size() - 1):
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var abx := b.x - a.x
		var abz := b.z - a.z
		var l2 := abx * abx + abz * abz
		if l2 < 0.0001:
			continue
		var f: float = clampf(((p.x - a.x) * abx
				+ (p.y - a.z) * abz) / l2, 0.0, 1.0)
		var dx := a.x + abx * f - p.x
		var dz := a.z + abz * f - p.y
		var d := sqrt(dx * dx + dz * dz)
		if d < float(best["d"]):
			best = {"t": float(cum[i]) + f * sqrt(l2), "d": d}
	return best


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
	var d: Vector3 = at["dir"]
	var right := Vector3(-d.z, 0.0, d.x)
	var pos: Vector3 = at["pos"] + right * float(v.lat)
	_mm[v.kind].set_instance_transform(v.idx,
		Transform3D(Basis(Vector3.UP, v.yaw),
			Vector3(pos.x, Y, pos.z)))
