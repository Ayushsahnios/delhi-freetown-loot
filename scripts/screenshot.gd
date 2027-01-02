extends Node
## Screenshot capture tool — renders the actual game server-side (Xvfb + software GL)
## and saves a PNG. Skips the select screen, starts as the first character, captures
## gameplay after a settle period.
##
## Usage:
##   xvfb-run -a godot --path . --rendering-driver opengl3 \
##     res://scenes/screenshot.tscn -- --out /tmp/shot.png --frames 90
##
## NEVER add --headless: captures need the real GL context Xvfb provides;
## headless never renders a frame, the capture hangs, and the run only dies
## at SIGTERM (two 15-30 min lost attempts, Nov 9). The script now refuses
## to run headless and exits 1 immediately instead of hanging.
##
## Options (after `--`):
##   --out PATH    output PNG path           (default /tmp/shot.png)
##   --title       capture the select screen (title) instead of gameplay;
##                 also saves each legend's portrait card and FAILS with a
##                 nonzero exit when any pair of cards is pixel-near-
##                 identical (issue 152 all-pink-portraits regression)
##   --frames N    frames to simulate first  (default 90)
##   --tp X,Z      teleport player to X,Z before settling
##   --day T       force time of day (0..1 of the day cycle) before settling
##   --no-card     dismiss the first-boot controls card before settling
##   --nclouds     hide the drifting cloud layer (issue #104: the alpha-
##                 blended cloud MultiMesh washes out the whole frame under
##                 software GL; this knob captures the city cloud-free)
##   --noglow       disable environment glow (issue #104 discriminator: on
##                 the compatibility renderer glow composites in LDR, which
##                 can wash bright noon skies out to white under software GL)
##   --no-hud      hide every HUD overlay layer (refs #293 eyeball
##                 captures: nameplate/clock/HP+stamina rails, minimap,
##                 touch controls, tutorial card) so captures read as
##                 the world alone
##   --no-beacon   hide mission-giver beacons (refs #293 attempt-12:
##                 the START HERE ring/beam/Label3D stands on the thana
##                 plaza in every eastward shopfront sightline and
##                 dominates street-side frames; --no-hud hides HUD
##                 layers only, not world-space markers)
##   --cam-elev M  lift the capture camera M meters above its chase
##                 spot, re-aiming at the same subject (refs #293
##                 attempt-8 doorway shot: a ~3 m vantage clears the
##                 stall-side trunk/canopy and crops the spawn-beacon
##                 text; the main controllers freeze for the capture
##                 frame so the chase ease cannot pull it back down)
##   --weather S   pin the weather state machine (refs #296): "clear"
##                 freezes it bone-dry, "rain" locks a full squall —
##                 makes captures deterministic instead of rolling the
##                 65%-per-day monsoon dice; the live weather state is
##                 printed with the capture for audit trails
##   --no-festival (refs #296 sweep-5) strips the Diwali dressing even
##                 inside the Nov 1-14 window — see scripts/festival.gd
##                 is_festival(); pair a pinned-weather shot with a
##                 --no-festival shot for clean before/after baselines
##   --closeup     with --title: after the standard card trio, re-frame
##                 each portrait SubViewport camera tight on the face
##                 and save an extra face crop per legend (refs #292:
##                 the swap's acceptance is *close-up* portraits that
##                 read as people, not puppets — title-card framing is
##                 a mid-shot; files land as <out-base>-closeup-*.png)
##   --card M      slam the #349 busted/gaya card in after settling
##                 ("busted" = PAKDE GAYE with a 4-star sub-line,
##                 "gaya" = GAYA with the desat wash); ~75 frames of
##                 title tween + bar breathing play out before the
##                 capture, saving the full-screen README/IG card shot

##   --no-onboard  retire the #271 first-5-minutes checklist card
##                 before settling (pairs with --no-card for a clean
##                 HUD-only capture)
##   --heat N      raise police heat N stars before settling (refs
##                 #397: wanted stars + the paan-shop bribe prompt only
##                 ever render while carrying heat)
##   --garage      park the player on the kaali-peeli showroom kerb
##                 before settling so its browse prompt shows (refs
##                 #397 garage prompt audit)
##   --food        park the player at the first chai stall before
##                 settling so the street-food prompt shows (refs #397
##                 shop prompt audit)
##   --paan        park the player at a paan counter (pairs with
##                 --heat) so the bribe prompt shows (refs #397)
##   --pause       open the pause menu after settling and capture it
##                 (add --settings to pre-expand the SETTINGS box)
##   --map         swing the full-screen city map open after settling
##                 with a mission target + waypoint pin so the whole
##                 legend renders (refs #397)
##   --toast TEXT  fire a HUD toast after settling and capture it
##                 mid-life (refs #397 toast audit)
##   --ledger      slam the midnight DAY'S BOOKS card in after settling
##                 (refs #397 ledger audit)
##   --stats       open the session stats page over the pause menu
##                 (refs #397 stats audit)
##   --credits     open the scrolling credits over the pause menu
##                 (refs #397 credits audit)
##   --touch       force the touch pad layer visible even on the
##                 capture rig's non-touch screen (refs #397 touch UI
##                 audit — set_active() hides it without a touchscreen)
const MAIN_SCENE := preload("res://scenes/main.tscn")

func _ready() -> void:
	# Capture-trap guard (refs #296 sweep-5 prep): fail fast and loud when
	# launched --headless — the render texture never yields a frame there,
	# so the settle loop below would hang until SIGTERM. Guard before any
	# scene is instantiated so the refusal costs seconds, not minutes.
	if DisplayServer.get_name() == "headless":
		printerr("screenshot.gd: refusing --headless run — captures need "
				+ "the Xvfb GL context (see usage header); "
				+ "no frame would ever render")
		get_tree().quit(1)
		return
	var out := "/tmp/shot.png"
	var frames := 90
	var tp := Vector2(INF, INF)
	var look := Vector2(INF, INF)
	var day := -1.0
	var card := true
	var nclouds := false
	var noglow := false
	var nohud := false
	var nobeacon := false
	var camelev := 0.0
	var weather := ""
	var finale := false
	var ending := false
	var metro := false
	var title := false
	var cardmode := ""
	var closeup := false
	var no_onboard := false
	var heat := 0.0
	var garage := false
	var food := false
	var paan := false
	var pause_open := false
	var settings_open := false
	var map_open := false
	var toast_text := ""
	var ledger := false
	var stats := false
	var credits := false
	var touch := false
	var args := OS.get_cmdline_user_args()
	for i in range(args.size()):
		var a: String = args[i]
		if a == "--out" and i + 1 < args.size():
			out = args[i + 1]
		elif a == "--frames" and i + 1 < args.size():
			frames = int(args[i + 1])
		elif a == "--no-card":
			card = false
		elif a == "--nclouds":
			nclouds = true
		elif a == "--noglow":
			noglow = true
		elif a == "--no-hud":
			nohud = true
		elif a == "--no-beacon":
			nobeacon = true
		elif a == "--cam-elev" and i + 1 < args.size():
			camelev = clampf(float(args[i + 1]), 0.5, 30.0)
		elif a == "--weather" and i + 1 < args.size():
			weather = String(args[i + 1])
		elif a == "--metro":
			metro = true
		elif a == "--finale":
			finale = true
		elif a == "--ending":
			ending = true
		elif a == "--title":
			title = true
		elif a == "--card" and i + 1 < args.size():
			cardmode = String(args[i + 1])
		elif a == "--closeup":
			closeup = true
		elif a == "--no-onboard":
			no_onboard = true
		elif a == "--heat" and i + 1 < args.size():
			heat = clampf(float(args[i + 1]), 0.0, 5.0)
		elif a == "--garage":
			garage = true
		elif a == "--food":
			food = true
		elif a == "--paan":
			paan = true
		elif a == "--pause":
			pause_open = true
		elif a == "--settings":
			settings_open = true
		elif a == "--map":
			map_open = true
		elif a == "--toast" and i + 1 < args.size():
			toast_text = String(args[i + 1])
		elif a == "--ledger":
			ledger = true
		elif a == "--stats":
			stats = true
		elif a == "--credits":
			credits = true
		elif a == "--touch":
			touch = true
		elif a == "--tp" and i + 1 < args.size():
			var bits := String(args[i + 1]).split(",")
			if bits.size() == 2:
				tp = Vector2(float(bits[0]), float(bits[1]))
		elif a == "--look" and i + 1 < args.size():
			var lb := String(args[i + 1]).split(",")
			if lb.size() == 2:
				look = Vector2(float(lb[0]), float(lb[1]))
		elif a == "--day" and i + 1 < args.size():
			day = clampf(float(args[i + 1]), 0.0, 1.0)

	var main := MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	if title:
		await _title_shot(main, out, frames, closeup)
		return
	if main.has_method("_start_game"):
		main._start_game(Game.CHARACTERS[0])
		if not card and main.has_method("_dismiss_controls_card"):
			main._dismiss_controls_card()
	# Refs #397: retire the checklist too when a capture wants the HUD
	# alone — the card parks its panel right over the HP/stamina rails.
	if no_onboard:
		var ob: Node = main.get("_onboarding")
		if ob != null and ob.has_method("_dismiss"):
			ob._dismiss()

	if day >= 0.0 and "day_t" in main:
		main.day_t = day

	if weather != "":
		var wpin: Node = main.get("_weather")
		if wpin != null and wpin.has_method("debug_pin"):
			wpin.debug_pin(weather)

	if nclouds:
		var clouds: Node3D = main.get("_cloud_layer")
		if clouds != null:
			clouds.visible = false

	if noglow:
		var we: WorldEnvironment = main.get("world_env")
		if we != null:
			we.environment.glow_enabled = false

	if nohud:
		# Refs #293 acceptance pass: eyeball captures should read as
		# the world, not the UI. Hiding the CanvasLayers (HUD rails,
		# minimap, touch controls, tutorial card) is enough — the
		# viewport texture then holds only the 3D scene.
		for cl: CanvasLayer in main.find_children("*", "CanvasLayer",
				true, false):
			cl.visible = false

	if nobeacon:
		# Refs #293 attempt-12: the START HERE intro beacon (ring, beam
		# and world-space Label3D, missions.gd _spawn_giver) stands on
		# the thana plaza in every eastward shopfront sightline, and
		# --no-hud hides CanvasLayers only — not 3D mission markers.
		# Hide every giver's visuals the same way _show_giver(id, false)
		# does; the per-frame giver tick skips hidden rings, so the
		# state holds for the whole settle window.
		var missions: Node = main.get("_missions")
		if missions != null:
			var givers: Dictionary = missions.get("_givers")
			for id in givers:
				var g: Dictionary = givers[id]
				for part in ["ring", "beam", "label"]:
					if g.has(part) and g[part] != null:
						(g[part] as Node3D).visible = false

	if tp.x != INF and main.get("player") != null:
		var p: Node3D = main.get("player")
		p.position = Vector3(tp.x, p.position.y, tp.y)
		# Aimed captures (sweep-5 capture matrix, refs #296): point the
		# player at a world spot so the follow cam frames it — the chase
		# anchor sits behind the player's -Z and looks over the shoulder.
		if look.x != INF:
			p.look_at(Vector3(look.x, p.global_position.y, look.y),
					Vector3.UP)
		# Chase-anchor snap (issue #419 closeout): _cam_anchor eases
		# toward the player at ~4.5/s from its first-boot spawn framing
		# (spawn + 10 up / 17 back, refs #95), so a long-range --tp left
		# the camera mid-flight near spawn for the whole settle window —
		# every capture framed the spawn block instead of the destination
		# (the acceptance-capture trap from the #419 handoff). Snap the
		# anchor to the chase pose at the player's new block so the
		# follow starts from the destination.
		main.set("_cam_anchor", p.global_position
				+ p.global_transform.basis.z * 5.5
				+ Vector3(0.0, 2.7, 0.0))

	# Refs #397 UI audit parking spots: stand the player where each
	# prompt-carrying system can see them, before the settle window.
	var plr: Node3D = main.get("player")
	if garage and main.get("_garage_pad") != null and plr != null:
		var pad: Node3D = main.get("_garage_pad")
		plr.position = Vector3(pad.global_position.x + 2.0,
				plr.position.y, pad.global_position.z + 2.0)
	if food and main.get("_food") != null and plr != null:
		var fd: Node = main.get("_food")
		if fd.has_method("stall_positions") \
					and not fd.stall_positions().is_empty():
			var stall: Vector3 = fd.stall_positions()[0]
			plr.position = Vector3(stall.x + 1.5, plr.position.y,
					stall.z + 1.5)
	if paan and plr != null \
				and not (main.get("_paan_shops") as Array).is_empty():
		var counter: Vector3 = main.get("_paan_shops")[0]
		plr.position = Vector3(counter.x + 1.5, plr.position.y,
				counter.z + 1.5)
	if heat > 0.0 and main.get("_police") != null:
		var pol: Node = main.get("_police")
		if pol.has_method("_raise"):
			pol._raise(heat)

	if metro and main.has_method("_capture_board_metro"):
		main._capture_board_metro()

	if finale or ending:
		var m: Node = main.get("_missions")
		if m != null:
			if finale:
				# Staged progress capture: chapters one cleared, Finale I unlocked.
				m.restore(0, {"kahani_sardarji": 1, "kahani_riya": 1, "kahani_monty": 1})
			if ending and m.has_method("show_ending_preview"):
				m.show_ending_preview()

	for i in range(frames):
		await get_tree().process_frame

	# Refs #397 UI audit screens: swing each overlay in after the world
	# has settled, let its own tweens/rolls play out, and keep the
	# capture frame inside that state. Exactly one screen per run — the
	# capture matrix scripts one screen per invocation.
	var screen_shot := ""
	if toast_text != "" and main.has_method("_show_toast"):
		main._show_toast(toast_text)
		# The toast's fade is TIME-based (hold + fade in wall-seconds); under
		# software GL a multi-frame wait outlives it. Pin it mid-life via the
		# bus's capture hook so the capture audits the real styling.
		var busp: CanvasLayer = main.get("_prompt_bus")
		if busp != null and busp.has_method("debug_pin_toast"):
			busp.debug_pin_toast(toast_text)
		for i in range(10):
			await get_tree().process_frame
		screen_shot = "toast"
	if ledger and main.has_method("_show_ledger_card"):
		main._show_ledger_card({"sources": {"missions": 240,
				"fares": 85, "finds": 20}, "rent": 40, "shortfall": 0})
		# Same time-tween trap as the toast: the ledger fades itself out
		# after 6 wall-seconds — pin it up for the capture.
		var lt: Tween = main.get("_ledger_tween")
		if lt != null and lt.is_valid():
			lt.kill()
		var lc: Control = main.get("_ledger_card")
		if lc != null:
			lc.visible = true
			lc.modulate.a = 1.0
		for i in range(10):
			await get_tree().process_frame
		screen_shot = "ledger"
	var pz: CanvasLayer = main.get("_pause")
	if (pause_open or stats or credits) and pz != null \
				and pz.has_method("_open"):
		pz._open()
		if settings_open and pz.has_method("_toggle_settings"):
			pz._toggle_settings()
		for i in range(40):
			await get_tree().process_frame
		screen_shot = "pause"
	if stats and main.has_method("_open_stats"):
		main._open_stats(true)
		for i in range(25):
			await get_tree().process_frame
		screen_shot = "stats"
	if credits and main.has_method("_open_credits"):
		main._open_credits(true)
		for i in range(30):
			await get_tree().process_frame
		screen_shot = "credits"
	if map_open and main.get("_map_screen") != null \
				and main.get("player") != null:
		var ms: Control = main.get("_map_screen")
		var p2: Node3D = main.get("player")
		var target := Vector3.INF
		var waypoint := Vector3.INF
		var lms: Array = main.get("_landmarks")
		if lms.size() >= 3:
			var lm_a: Dictionary = lms[1]
			var lm_b: Dictionary = lms[2]
			var pa: Vector3 = lm_a.get("pos", Vector3.ZERO)
			var pb: Vector3 = lm_b.get("pos", Vector3.ZERO)
			target = Vector3(pa.x, 0.0, pa.z)
			waypoint = Vector3(pb.x, 0.0, pb.z)
		ms.open(p2.global_position, p2.rotation.y, target, waypoint)
		for i in range(30):
			await get_tree().process_frame
		screen_shot = "map"
	if touch and main.get("_touch") != null:
		(main.get("_touch") as CanvasLayer).visible = true
		for i in range(5):
			await get_tree().process_frame
		screen_shot = "touch"
	if screen_shot != "":
		print("ui screen captured: ", screen_shot)

	if cardmode != "":
		# Issue #349 acceptance: slam the busted/gaya card in post-settle
		# and let the title tween + bar breathing play out (~75 frames)
		# before the capture. This runs after --no-hud, so a paired flag
		# gives a clean world under the card.
		var bc: Node = main.get("_busted_card")
		if bc != null and bc.has_method("show_busted"):
			if cardmode == "busted":
				bc.show_busted(4, 400)
			else:
				bc.show_wasted()
			# ~25 frames is plenty under software GL: the flash-in tween is
			# wall-clock fast (0.14-0.22 s); the old 75-frame wait burned
				# ~2 wall-minutes per capture for no extra state.
			for i in range(25):
				await get_tree().process_frame

	if camelev > 0.0:
		# Refs #293 attempt 8 (doorway shot): lift the settled chase cam
		# M meters, re-aim at the player's head (the chase look point),
		# and freeze main's per-frame controllers — the chase ease would
		# otherwise pull the camera back down before the capture frame.
		var cam = main.get("camera")
		var pl: Node3D = main.get("player")
		if cam is Camera3D and pl != null:
			cam.global_position += Vector3.UP * camelev
			cam.look_at(pl.global_position + Vector3(0.0, 1.45, 0.0))
			main.set_process(false)
			main.set_physics_process(false)
			await get_tree().process_frame

	var img := get_viewport().get_texture().get_image()
	img.save_png(out)
	print("screenshot saved: ", out)
	if main.get("player") != null:
		print("player at: ", main.get("player").position)
	var wstate: Node = main.get("_weather")
	if wstate != null:
		print("weather: ", wstate.get("label"),
				" intensity=%.3f" % wstate.get("intensity"),
				" cloud=%.3f" % wstate.get("cloud"),
				" wetness=%.3f" % wstate.get("wetness"))
	var jsrc: Node = main.get("_traffic")
	if jsrc != null and jsrc.has_method("jam_debug"):
		var jd: Dictionary = jsrc.jam_debug()
		print("jam: active=%s name=%s gaprun=%d on_jam_road=%d target=%d fleet=%d"
				% [str(jd.get("active", false)), jd.get("name", ""),
				int(jd.get("gaprun", 0)), int(jd.get("on_jam_road", 0)),
				int(jd.get("target", 0)), int(jd.get("fleet", 0))])
	# Sprint #430 slice 15 (gate 4, issue #459): the gali crawl
	# weaves — mixed-speed overtakes counted, not asserted.
	var gt: Node = main.get("_gali_ricks")
	if gt != null and gt.has_method("weave_report"):
		var wr: Dictionary = gt.weave_report()
		var lo_s := "n/a"
		var hi_s := "n/a"
		if is_finite(float(wr.get("lat_lo", INF))):
			lo_s = "%.2f" % float(wr.get("lat_lo", 0.0))
		if is_finite(float(wr.get("lat_hi", -INF))):
			hi_s = "%.2f" % float(wr.get("lat_hi", 0.0))
		print("gali-weave: overtakes=%d passing=%d side_by_side=%d lat=[%s,%s]" % [
				int(wr.get("overtakes", 0)), int(wr.get("passing", 0)),
				int(wr.get("side_by_side", 0)), lo_s, hi_s])
	# Crowd diagnostics (issue #427): the bazaar-core repro capture showed
	# zero pedestrians while every data-side gate counted them — print the
	# pedestrian manager's own read-backs plus where the visible walkers
	# actually stand, so a capture can never again disagree with the gates
	# silently. Nearest-to-player distance exposes a squad that spawned
	# "successfully" 90 m away; the y-band exposes under-ground or
	# floating spawns.
	var peds: Node = main.get("_peds")
	if peds != null and peds.has_method("life_debug"):
		var ld: Dictionary = peds.life_debug()
		print("crowd: base=%d/%d zone=%d/%d scale=%.2f night=%.2f rush=%.2f" % [
				int(ld.get("base_visible", -1)), int(ld.get("base_target", -1)),
				int(ld.get("zone_visible", -1)), int(ld.get("zone_target", -1)),
				float(ld.get("crowd_scale", 1.0)), float(ld.get("night", 0.0)),
				float(ld.get("rush", 0.0))])
	if peds != null and peds.has_method("walker_list"):
		var vis := 0
		var on_frame := 0
		var nearest := INF
		var min_y := INF
		var max_y := -INF
		var pl2: Node3D = main.get("player")
		var cam := get_viewport().get_camera_3d()
		# Sprint #430 slice 16 (dress gate): the outfit mix, measured —
		# visible walkers counted by wardrobe branch (issue #134 roll:
		# western / kurta / lungi / saree), so a drift back to a
		# western-heavy crowd can never pass the gates silently.
		var west := 0
		var kurtas := 0
		var lungis := 0
		var sarees := 0
		var other := 0
		for w: Dictionary in peds.walker_list():
			if not bool(w.get("visible", false)):
				continue
			vis += 1
			var wid: Dictionary = w.get("id", {})
			var of := int(wid.get("outfit", -1))
			if of == 0:
				west += 1
			elif of == 1:
				kurtas += 1
			elif of == 2:
				lungis += 1
			elif of == 3:
				sarees += 1
			else:
				other += 1
			var wp: Vector3 = w.get("pos", Vector3.INF)
			if not wp.is_finite():
				continue
			min_y = minf(min_y, wp.y)
			max_y = maxf(max_y, wp.y)
			# Sprint #430 slice 14 (gate 3): on-screen density, measured —
			# count the visible walkers the capture camera actually frames.
			if cam != null and cam.is_position_in_frustum(
					wp + Vector3(0.0, 0.9, 0.0)):
				on_frame += 1
			if pl2 != null:
				nearest = minf(nearest, Vector2(wp.x - pl2.position.x,
						wp.z - pl2.position.z).length())
		var near_s := "n/a"
		if is_finite(nearest):
			near_s = "%.1f m" % nearest
		var band_s := "n/a"
		if is_finite(min_y):
			band_s = "%.2f..%.2f" % [min_y, max_y]
		print("walkers: visible=%d total=%d nearest_to_player=%s y_band=%s on_frame=%d" % [
				vis, peds.walker_list().size(), near_s, band_s, on_frame])
		# Sprint #430 slice 16 (dress gate): the measured outfit mix
		# printed beside the density numbers — the dress element's
		# acceptance line in every gameplay capture.
		print("dress: western=%d kurta=%d lungi=%d saree=%d other=%d (of %d visible)" % [
				west, kurtas, lungis, sarees, other, vis])
	get_tree().quit()


## Issue 152 reproduction + CI gate: capture the select screen itself —
## the full board plus each legend's portrait card from its own
## SubViewport — then quit nonzero when any pair of cards is
## pixel-near-identical (the all-pink-portraits regression).
func _title_shot(main: Node, out: String, frames: int,
		closeup := false) -> void:
	for i in range(frames):
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(out)
	print("screenshot saved: ", out)
	var names := ["sardarji", "riya", "monty"]
	var cards: Array[Image] = []
	var views: Array = main.get("_portrait_views")
	for idx in range(views.size()):
		var card: Image = views[idx].get_texture().get_image()
		var label := String(names[idx]) if idx < names.size() else str(idx)
		var p := out.get_base_dir().path_join(
				out.get_file().get_basename() + "-" + label + ".png")
		card.save_png(p)
		print("title card saved: ", p)
		cards.append(card)
	if closeup:
		# Refs #292: the acceptance is close-up portraits — capture the
		# face crops while the views are still live, before the gate.
		await _closeup_cards(views, names,
				main.get("_portrait_models"), out)
	var worst := 1.0e9
	for a in range(cards.size()):
		for b in range(a + 1, cards.size()):
			var d := _mean_abs_diff(cards[a], cards[b])
			var pair := "%s/%s" % [String(names[a]), String(names[b])] \
				if a < names.size() and b < names.size() \
				else "%d/%d" % [a, b]
			print("title card diff %s: %.2f" % [pair, d])
			worst = minf(worst, d)
	if worst < 2.0:
		printerr("TITLE CARDS NOT DISTINCT (worst pair mean diff %.2f < 2.0)" % worst)
		get_tree().quit(1)
	else:
		print("title cards distinct: worst pair mean diff %.2f" % worst)
		get_tree().quit(0)


## Issue 292 close-up pass: re-frame each legend's portrait
## SubViewport camera tight on the face. The card cameras sit at a
## mid-shot distance (fov 30, 2.3 m); parking one at portrait distance
## on the legend's face line — eye height tracks each legend's own
## body height — yields a face-filling crop for the owner's eyeball
## pass vs art-ref-1. The SubViewports keep rendering (LivelyRig bone
## poses stay live), so two frames after the re-aim the texture holds
## the tight framing; the distinctness gate above still runs on the
## standard mid-shot cards.
func _closeup_cards(views: Array, names: Array, models: Array,
		out: String) -> void:
	for idx in range(views.size()):
		var vp: SubViewport = views[idx]
		var cams := vp.find_children("*", "Camera3D", true, false)
		if cams.is_empty():
			continue
		var cam: Camera3D = cams[0]
		var h: float = 1.72
		if idx < Game.CHARACTERS.size():
			h = float(Game.CHARACTERS[idx].get("height", 1.72))
		# Handoff audit 14:27 Nov-13: aiming at h - 0.12 lands on the
		# hairline (hair-only crops for monty/riya). The rig head sits
		# lower in the height field; aim at h - 0.25 so the face plane
		# fills the frame.
		var face_y := h - 0.25
		cam.fov = 22.0
		# Handoff audit 22:15 Nov-13: a FIXED +Z station crops whatever
		# the title idle happens to show — the select screen rotates
		# every legend holder at 0.7 rad/s (main.gd _process), so two of
		# three crops landed back-of-head. Orbit instead: read each
		# holder's live global basis, flatten to the floor, and park the
		# camera on the FACE bearing at portrait distance (spawn() authors
		# holders facing -Z, so forward = -basis.z).
		var focus := Vector3(0.0, face_y - 0.01, 0.0)
		var station := Vector3(0.0, face_y + 0.06, 0.85)
		var rig: Node3D = models[idx] if idx < models.size() else null
		if rig != null:
			var fwd := -rig.global_transform.basis.z
			fwd.y = 0.0
			fwd = fwd.normalized() \
					if fwd.length_squared() > 0.0001 \
					else Vector3(0.0, 0.0, -1.0)
			focus = Vector3(rig.global_position.x, face_y - 0.01,
					rig.global_position.z)
			station = focus + fwd * 0.85 + Vector3.UP * 0.07
		cam.global_position = station
		cam.look_at(focus)
		await get_tree().process_frame
		await get_tree().process_frame
		var label := String(names[idx]) if idx < names.size() else str(idx)
		var p := out.get_base_dir().path_join(
				out.get_file().get_basename() + "-closeup-" + label + ".png")
		vp.get_texture().get_image().save_png(p)
		print("close-up card saved: ", p)


## Mean absolute per-channel difference (0..255 scale) of two images;
## a size mismatch counts as fully different.
func _mean_abs_diff(a: Image, b: Image) -> float:
	if a.get_size() != b.get_size():
		return 255.0
	var total := 0.0
	var samples := 0
	for y in range(a.get_height()):
		for x in range(a.get_width()):
			var ca := a.get_pixel(x, y)
			var cb := b.get_pixel(x, y)
			total += absf(ca.r8 - cb.r8) + absf(ca.g8 - cb.g8) \
				+ absf(ca.b8 - cb.b8)
			samples += 3
	return total / float(maxi(samples, 1))
