extends Node3D
## Delhi Freetown Loot — from-scratch build. All content procedural, no assets.

const BLOCK := 34.0
const ROAD := 12.0
const PITCH := BLOCK + ROAD
const GRID := 11
const WORLD := GRID * PITCH
const DAY_LEN := 240.0
## Auto-stand rent per in-game day (issue #219): comes off at the
## midnight rollover; a shortfall warns, never kills. Tuned in the
## economy pass (issue #210) to ~25% of median hustle income.
const AUTO_STAND_RENT := 120
## Debut wallet (issue #210): petty cash so day one can buy chai while
## the fare meter warms up. Applied to a fresh game and to each
## legend's first outing (per-legend wallets persist after that).
const START_CASH := 80

const PlayerScript := preload("res://scripts/player.gd")
const AutoScript := preload("res://scripts/auto.gd")
const Garage := preload("res://scripts/garage.gd")
const GaragePad := preload("res://scripts/garage_pad.gd")
const TrafficScript := preload("res://scripts/traffic.gd")
const VehiclesScript := preload("res://scripts/vehicles.gd")
const PedestrianScript := preload("res://scripts/pedestrians.gd")
const DailyLifeScript := preload("res://scripts/daily_life.gd")
const HealthScript := preload("res://scripts/health.gd")
const PoliceScript := preload("res://scripts/police.gd")
const MissionScript := preload("res://scripts/missions.gd")
const AudioScript := preload("res://scripts/audio.gd")
const RadioScript := preload("res://scripts/radio.gd")
const ChaseScript := preload("res://scripts/chase_music.gd")
const BustedCardScript := preload("res://scripts/busted_card.gd")
const ScoreScript := preload("res://scripts/score.gd")
const LodScript := preload("res://scripts/lod.gd")
const QualityScript := preload("res://scripts/quality.gd")
const MiniMapScript := preload("res://scripts/minimap.gd")
const MapScreenScript := preload("res://scripts/map_screen.gd")
const RouteArrowScript := preload("res://scripts/route_arrow.gd")
const CharactersScript := preload("res://scripts/characters.gd")
const PromptBus := preload("res://scripts/prompt_bus.gd")
const HudStars := preload("res://scripts/hud_stars.gd")
const WeaponsScript := preload("res://scripts/weapons.gd")
const PickupsScript := preload("res://scripts/pickups.gd")
const PostOverlayScript := preload("res://scripts/post_overlay.gd")
const SafehouseScript := preload("res://scripts/safehouse.gd")
const ArmsShopScript := preload("res://scripts/arms_shop.gd")
const HudWeaponScript := preload("res://scripts/hud_weapon.gd")
const FoodScript := preload("res://scripts/food.gd")
const InteriorsScript := preload("res://scripts/interiors.gd")
const WardrobeScript := preload("res://scripts/wardrobe.gd")
const WeatherScript := preload("res://scripts/weather.gd")
const MonsoonScript := preload("res://scripts/monsoon.gd")
const RainGearScript := preload("res://scripts/raingear.gd")
const TouchControlsScript := preload("res://scripts/touch_controls.gd")
const PauseScript := preload("res://scripts/pause.gd")
const CreditsScript := preload("res://scripts/credits.gd")
const StatsPageScript := preload("res://scripts/stats_page.gd")
const MeshTools := preload("res://scripts/meshtools.gd")
const RoadsScript := preload("res://scripts/roads.gd")
const OsmCityScript := preload("res://scripts/osm_city.gd")
const OsmChandniScript := preload("res://scripts/osm_chandni.gd")
const GaliTrafficScript := preload("res://scripts/gali_traffic.gd")
const OsmRajpathScript := preload("res://scripts/osm_rajpath.gd")
const FurnitureScript := preload("res://scripts/street_furniture.gd")
const DressingScript := preload("res://scripts/delhi_dressing.gd")
const CityDressingScript := preload("res://scripts/city_dressing.gd")
const SignageScript := preload("res://scripts/signage.gd")
const DelhiDressing3Script := preload("res://scripts/delhi_dressing3.gd")
const Interiors3Script := preload("res://scripts/interiors3.gd")
const Interiors2Script := preload("res://scripts/interiors2.gd")
const NightShopsScript := preload("res://scripts/night_shops.gd")
const FestivalScript := preload("res://scripts/festival.gd")
const ClutterScript := preload("res://scripts/world_clutter.gd")
const MetroScript := preload("res://scripts/metro.gd")
const RailwayScript := preload("res://scripts/railway.gd")
const TaxiScript := preload("res://scripts/taxi.gd")
const CourierScript := preload("res://scripts/courier.gd")
const FacadesScript := preload("res://scripts/facades.gd")
const PhotoScript := preload("res://scripts/photo.gd")
const WildlifeScript := preload("res://scripts/wildlife.gd")
const OnboardingScript := preload("res://scripts/onboarding.gd")
const HINDI_FONT := preload("res://assets/fonts/NotoSansDevanagari-Bold.ttf")
const GURMUKHI_FONT := preload("res://assets/fonts/NotoSansGurmukhi-Regular.ttf")

## Rideable metro shuttle (issue #98 part 2): boarding state, queued
## boarding while the train is en route, and the interior-cam anchors.
var _metro: MetroScript = null
var _railway: RailwayScript = null
var _wildlife: WildlifeScript = null
## Issue #271: first-5-minutes goal checklist card — fresh saves only.
var _onboarding: OnboardingScript = null
var _metro_riding := false
var _metro_wait := -1
var _metro_board_idx := -1
var _cam_look_pt := Vector3(0.0, 2.0, 0.0)

const SKY_DAY := Color(0.53, 0.81, 0.92)
const SKY_DUSK := Color(0.88, 0.48, 0.22)
const SKY_NIGHT := Color(0.04, 0.06, 0.19)
## Night & neon (issue #435): warm city-glow horizon band after dark —
## lit-street bounce at the skyline instead of a flat black seam.
const CITY_GLOW := Color(0.42, 0.24, 0.12)
const STORM_SKY := Color(0.22, 0.25, 0.30)
## Dust-haze atmosphere + warm grade (issue 132), pushed toward the
## art-ref warm-noon look (issue 164): golden noon sun, amber dusk
## band, cool-amber shadow fill, and a warm-neutral night haze so the
## sodium lamp pools keep reading amber after dark.
const SUN_DAY := Color(1.0, 0.90, 0.72)
const SUN_DUSK := Color(1.0, 0.58, 0.30)
const SUN_NIGHT := Color(0.50, 0.58, 0.78)
const AMB_DAY := Color(0.74, 0.72, 0.66)
const AMB_NIGHT := Color(0.33, 0.31, 0.30)
## Issue #392: the noon haze thickens and darkens — dry-season dust,
## not a cheerful golden filter.
const FOG_DAY := 0.0052
## Night & neon (issue #435): slightly denser, warm-leaning night fog
## so lit surfaces at distance fade into a city glow, not black.
const FOG_NIGHT := 0.0024
const FOG_COL_DAY := Color(0.76, 0.70, 0.56)
const FOG_COL_NIGHT := Color(0.20, 0.14, 0.12)
const ROAD_TINT_DRY := Color(1.0, 1.0, 1.0)
const ROAD_TINT_WET := Color(0.45, 0.47, 0.58)
const PALETTE := [
	Color(0.85, 0.78, 0.66), Color(0.79, 0.64, 0.48), Color(0.71, 0.72, 0.76),
	Color(0.85, 0.56, 0.42), Color(0.62, 0.71, 0.78), Color(0.88, 0.84, 0.75),
]

var player: CharacterBody3D
var camera: Camera3D
var sun: DirectionalLight3D
var world_env: WorldEnvironment
var _sun_shadows_wanted := true
var _quality_mode := "auto"      ## stored preset: auto | high | low (issue 270)
var _quality_low := false        ## effective state, after force mode / auto-drop
var _quality_watch: Node = null  ## AUTO-mode FPS sampler (quality.gd Watch)
var _sky_mat: ProceduralSkyMaterial = null
var _cloud_layer: Node3D = null
var _cloud_mat: StandardMaterial3D = null

var day_t := 0.32
## Last frame's day_t (issue #219): a wrap = midnight = rent + ledger.
## -1.0 = unset, so a fresh boot or save load never fires it falsely.
var _prev_day_t := -1.0
var current_auto: CharacterBody3D = null
## Kaali-Peeli garage (issue #347): the ladder data + owned-vehicle
## state rides every save; the pad below is its street presence.
var _garage := Garage.new()
var _garage_pad: Node3D = null
var _autos: Array[CharacterBody3D] = []
var _speed_bumps: Array = []
var _cp_masks: Array = []
var _osm_masks: Array = []
var _rng := RandomNumberGenerator.new()
var _playing := false
var _traffic: Node
var _peds: Node
var _hud_name: Label
var _hud_clock: Label
var _hud_day: Label
var _select_layer: CanvasLayer
var _chars := CharactersScript.new()
var _portrait_models: Array[Node3D] = []
var _portrait_views: Array[SubViewport] = []
var _cam_anchor := Vector3.ZERO
var _health: Node
var _landmarks: Array[Dictionary] = []
var _dead := false
var _impact_cd := 0.0
var _audio: Node
var _radio: Node
var _chase: Node
var _score: Node
var _chase_radio_paused := false
var _minimap: Control
var _map_screen: Control
var _route_arrow: Control
var _waypoint := Vector3.INF
var _food: Node
var _interiors: Node
var _interiors3: Node
var _interiors2: Node
var _night_shops: Node
var _festival: Node = null
var _wardrobe: WardrobeScript
var _taxi: Node
var _courier: Node
var _photo: Node
var _hud_hp_bg: ColorRect
var _hud_hp_fill: ColorRect
var _hud_hp_text: Label
var _hud_stars: Control
## Issue #398: the one bottom-band prompt + toast surface (audit U1/U18).
var _prompt_bus: CanvasLayer
## Combat core (issue #388).
var _weapons: Node = null
var _pickups: Node3D = null
var _hud_weapon: Control = null
var _hud_armor_bg: ColorRect
var _hud_armor_fill: ColorRect
var _shake_amp := 0.0
## Economy sinks (issue #394).
var _safehouse: Node3D = null
var _arms_shop: Node3D = null
var _paan_shops: Array[Vector3] = []
var _paan_table_mesh: Mesh
var _paan_crate_mesh: Mesh
var _hawker_spots: Array[Dictionary] = []
var _hud_stam_bg: ColorRect
var _hud_stam_fill: ColorRect
var _last_stars := 0
var _stars_escaping := false
var _blink_t := 0.0
var _hud_radio: Label
var _police: Node
var _missions: Node
var _chaos_cd := 0.0
## Issue #348: wrong-side escape pricing during a live jam —
## position-delta velocity across frames, per-vehicle reset, and the
## ping cadence; the e-challan lands once per jam.
const JAM_FINE_RS := 60
var _drive_prev := Vector3.INF
var _drive_auto_id := 0
var _jam_side_cd := 0.0
var _flash: ColorRect
var _fade: ColorRect
var _hud_msg: Label
var _controls_card: CanvasLayer = null
var _card_alive := 0.0
var _flash_tween: Tween
var _ledger_card: Control
var _ledger_tween: Tween
var _hud_radio_tween: Tween
var _char_states := {}
var _switch_lock := 0.0
var _switch_pending_release := false
var _chandni_seen := false
var _gali_ricks: Node3D = null
var _weather: WeatherScript
var _monsoon: MonsoonScript
var _raingear: RainGearScript
var _road_mat: StandardMaterial3D
var _applied_wet := -1.0
var _touch: CanvasLayer
var _pause: CanvasLayer
var _busted_card: CanvasLayer
var _credits: CanvasLayer
var _stats_page: CanvasLayer
## Distance driven this session, in metres (issue #211 stats page).
var _stat_m := 0.0
var _districts := {}
var _cur_district: MeshTools = null
var _tree_trunk_xfs: Array[Transform3D] = []
var _tree_crown_xfs: Array[Transform3D] = []
var _bunt_pole_xfs: Array[Vector3] = []
var _tank_xfs: Array[Transform3D] = []
var _ac_xfs: Array[Transform3D] = []
var _dish_xfs: Array[Transform3D] = []
# Issue 293 bazaar-goods slice: stall-top produce crates — mesh per
# kind (null marks a failed load -> slab fallback) and their transforms.
var _stall_crate_meshes: Dictionary = {}
var _stall_crate_xfs: Dictionary = {}
var _pillar_xfs: Array[Transform3D] = []
var _metro_seg_xfs: Array[Transform3D] = []
var _win_xfs: Array[Transform3D] = []
var _win_lit_xfs: Array[Transform3D] = []
var _frame_xfs: Array[Transform3D] = []
var _balcony_xfs: Array[Transform3D] = []
var _shutter_xfs: Array[Transform3D] = []
var _anim_shutter_xfs: Array[Transform3D] = []
var _anim_shutter_mm: MultiMeshInstance3D = null
var _daily_life: Node = null
var _interior_xfs: Array[Transform3D] = []
var _shoptrim_xfs: Array[Transform3D] = []
var _arch_xfs: Array[Transform3D] = []
var _win_lit_mat: StandardMaterial3D = null
var _street_lights: Array[OmniLight3D] = []
var _flood_lights: Array[OmniLight3D] = []
var _glow_mats: Array[StandardMaterial3D] = []
var _lamp_pole_xfs: Array[Transform3D] = []
var _lamp_head_xfs: Array[Transform3D] = []


func _ready() -> void:
	_rng.randomize()
	_build_environment()
	var boot := PauseScript.load_settings()
	PauseScript.apply_audio(boot)
	_sun_shadows_wanted = bool(boot.get("shadows", true))
	sun.shadow_enabled = _sun_shadows_wanted
	# Graphics preset (issue 270): the stored mode is honoured BEFORE the
	# city builds, so LOW boots straight into short draw distances instead
	# of building far tiers and culling them after the fact.
	_quality_mode = QualityScript.sanitize(String(boot.get("quality", "auto")))
	_quality_low = QualityScript.effective_low(_quality_mode)
	LodScript.tier_scale = QualityScript.LOW_LOD_SCALE if _quality_low else 1.0
	PedestrianScript.crowd_scale = QualityScript.LOW_CROWD_SCALE if _quality_low else 1.0
	TrafficScript.density_scale = QualityScript.LOW_CROWD_SCALE if _quality_low else 1.0
	QualityScript.apply_sun(sun, _quality_low)
	_weather = WeatherScript.new()
	add_child(_weather)
	_weather.setup()
	_weather.thunder_flash.connect(_on_thunder)
	_build_city()
	_build_landmarks()
	_build_street_lights()
	# Shopfront night dressing (issue #265): warm doorway spill, bilingual
	# neon name boards and hanging bulb strings at the enterable shops —
	# emissive materials ramping with the dusk curve (see _update_day).
	_night_shops = NightShopsScript.new()
	add_child(_night_shops)
	_night_shops.setup(WORLD, PITCH, ROAD)
	_build_paan_shops()
	_food = FoodScript.new()
	add_child(_food)
	_food.setup(_landmarks)
	# Diwali festival window (issue #263): Nov 1-14 or --festival —
	# string lights, threshold diyas, river fireworks, food surge.
	if FestivalScript.is_festival():
		_festival = FestivalScript.new()
		add_child(_festival)
		_festival.setup(WORLD, PITCH, ROAD, _block_center(9, 8))
		_food.set_festival(true)
	# Walk-in interiors (issue #183): the halwai shop and the dhaba
	# corner take customers — counter service through the food system,
	# a chime on the sweet-shop door, idle locals inside.
	_interiors = InteriorsScript.new()
	add_child(_interiors)
	_interiors.setup(WORLD, PITCH, ROAD, _food)
	# Legend wardrobe (issue #223): tailor racks beside the walk-in shop
	# counters sell alternate outfits per legend — recolor + accessory
	# swap through the existing dress_legend path, wallet-priced and
	# persisted in the save.
	_wardrobe = WardrobeScript.new()
	add_child(_wardrobe)
	_wardrobe.setup(_interiors.rack_positions())
	# Walk-in interiors slice 3 (issue #224): the chemist counter on the
	# India Gate lawns and the second dhaba seating nook on the thana
	# plaza — MEDS first-aid service, chai/paratha, door chime.
	_interiors3 = Interiors3Script.new()
	add_child(_interiors3)
	_interiors3.setup(WORLD, PITCH, ROAD, _food)
	# Walk-in interiors slice 2 (issue #206): kirana general store at the
	# Connaught Place block edge, walk-in paan shop by the thana plaza
	# and a pavement bookstore at the park corner — water/biscuit and
	# paan/soda counter service, free shelf browsing, and the paan
	# counter joins the [B] bribe network.
	_interiors2 = Interiors2Script.new()
	add_child(_interiors2)
	_interiors2.setup(WORLD, PITCH, ROAD, _food)
	_paan_shops.append(_interiors2.paan_shop_position())
	_taxi = TaxiScript.new()
	add_child(_taxi)
	_taxi.setup(_landmarks)
	_courier = CourierScript.new()
	add_child(_courier)
	_courier.setup(_landmarks)
	_traffic = TrafficScript.new()
	add_child(_traffic)
	_traffic.setup(WORLD, PITCH, ROAD, GRID + 1)
	_traffic.set_speed_bumps(_speed_bumps)
	# Issue #348: jam events announce themselves on the HUD toast.
	_traffic.jam_started.connect(
			func(n: String): _show_toast("JAM · " + n))
	# Monsoon street dressing (issue #225): pooling puddles, awning
	# drips and wheel spray — pooled instances driven by the weather.
	_monsoon = MonsoonScript.new()
	add_child(_monsoon)
	_monsoon.setup(WORLD, PITCH, ROAD, GRID + 1)
	_monsoon.register_traffic(_traffic)
	# Preset crowd cap (issue 270): static, so the LOW target applies on
	# the first life-pattern tick without touching spawn logic. The
	# traffic wave ceiling rides the same static (issue #268).
	PedestrianScript.crowd_scale = QualityScript.LOW_CROWD_SCALE if _quality_low else 1.0
	TrafficScript.density_scale = QualityScript.LOW_CROWD_SCALE if _quality_low else 1.0
	_peds = PedestrianScript.new()
	add_child(_peds)
	_peds.setup(WORLD, PITCH, ROAD, GRID + 1)
	# Monsoon crowd gear (issue #221): near walkers carry umbrellas
	# and rain jackets while it pours, and every fabric soaks dark
	# then dries back out — driven straight off the weather state.
	_raingear = RainGearScript.new()
	add_child(_raingear)
	_raingear.setup(_peds)
	# Gameplay-critical strips (issue #181): the bazaar, Connaught Place
	# and Purani Dilli all carry crowd zones, plus the two social
	# districts from issue #97. Zones within ZONE_WAKE of each other share
	# one 40-shopper squad, so overlapping Old Delhi blocks read as one
	# continuous busy belt rather than two thin pockets.
	_peds.set_crowd_zone(_block_center(4, 7) + Vector3(6.0, 0.0, 0.0), 46.0)
	_peds.set_crowd_zone(_block_center(5, 5), 40.0)
	_peds.set_crowd_zone(_block_center(3, 7) + Vector3(0.0, 0.0, 6.0),
			36.0, true)
	_peds.set_crowd_zone(_block_center(2, 8) + Vector3(0.0, 0.0, -8.0),
			40.0, true)
	# Gali life A (issue #418): the real bazaar core — gali zone.
	_peds.set_crowd_zone(_block_center(2, 7), 46.0, true)
	_peds.set_crowd_zone(_block_center(9, 8) + Vector3(-11.0, 0.0, 0.0), 40.0)
	# Street behaviors (issue #207): paan-eater pauses at the counters.
	_peds.register_paan_counters(_paan_shops)
	_daily_life = DailyLifeScript.new()
	add_child(_daily_life)
	_daily_life.setup_shutters(_anim_shutter_mm, _anim_shutter_xfs)
	_daily_life.register_life(_peds, _food)
	_daily_life.register_traffic(_traffic)
	_audio = AudioScript.new()
	add_child(_audio)
	_audio.setup()
	_audio.register_world(_food, _traffic)
	# Street sound (issue #445): the gali crawl was built with the city
	# above; it registers here so cycle rickshaws ring their bells
	# weaving past the shopper.
	if _gali_ricks != null:
		_audio.register_gali(_gali_ricks)
	# Sacred soundscape anchors (issue #267): the mandir voices sit at
	# the Purani Dilli temple gate — the same corner the shrine and gate
	# dressing occupy — and the evening call comes from the block's far
	# side, matching the block-center convention of the dressing slices.
	var pd_anchor := Vector2(-WORLD / 2.0 + 3 * PITCH + ROAD / 2.0,
			-WORLD / 2.0 + 7 * PITCH + ROAD / 2.0)
	_audio.set_sacred_anchors(
			Vector3(pd_anchor.x - 8.0, 2.5, pd_anchor.y + 2.0),
			Vector3(pd_anchor.x + 10.0, 2.5, pd_anchor.y - 8.0))
	_radio = RadioScript.new()
	add_child(_radio)
	_radio.setup()
	# Festival radio IDs ride the same window as the dressing (#263).
	if _festival != null:
		_radio.set_festival(true)
	_chase = ChaseScript.new()
	add_child(_chase)
	_chase.setup()
	_score = ScoreScript.new()
	add_child(_score)
	_score.setup()
	camera = Camera3D.new()
	# Draw distance (issue 167): the city fits in a 506 m square, so an
	# 800 m far plane still takes in every rooftop corner-to-corner
	# (diagonal 715 m) while trimming the default 4000 m clip volume.
	camera.far = 800.0
	add_child(camera)
	_build_hud()
	_build_select_ui()
	# Title theme (issue #209): the score suite plays under character
	# select until a legend is picked.
	_score.play_title()
	_touch = TouchControlsScript.new()
	add_child(_touch)
	_pause = PauseScript.new()
	_pause.setup(self)
	add_child(_pause)
	# Issue #349: full-screen PAKDE GAYE / GAYA cards live on layer 25,
	# above the respawn fade but under the pause menu (layer 30).
	_busted_card = BustedCardScript.new()
	add_child(_busted_card)
	_credits = CreditsScript.new()
	_credits.setup(self)
	add_child(_credits)
	_stats_page = StatsPageScript.new()
	_stats_page.setup(self)
	add_child(_stats_page)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	get_tree().root.close_requested.connect(_save_game)


func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	if connected:
		_show_toast("GAMEPAD CONNECTED")


# ---------------------------------------------------------------- environment

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_top_color = SKY_DAY
	_sky_mat.sky_horizon_color = SKY_DAY
	_sky_mat.ground_bottom_color = Color(0.22, 0.24, 0.22)
	_sky_mat.ground_horizon_color = Color(0.55, 0.60, 0.62)
	var sky := Sky.new()
	sky.sky_material = _sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = AMB_DAY
	env.ambient_light_energy = 0.32
	# Filmic tonemap + soft bloom: sunlit facades and the emissive night
	# windows get gentle halos instead of clipping to white. The web build
	# runs the compatibility renderer, where glow composites in LDR (no HDR
	# buffer), so intensity/bloom stay conservative and the threshold high
	# or the whole frame washes out (issue #76).
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.94
	env.glow_enabled = true
	env.glow_intensity = 0.26
	env.glow_bloom = 0.045
	env.glow_hdr_threshold = 1.29
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	# Dust-haze atmosphere (issue 132): exponential aerial fog with a
	# warm-gray tint and a subtle ground-height bias — distance reads
	# hazy Delhi noon, not crisp generic. Density and color are
	# day-driven in _update_day so night keeps its lamp pools.
	# Haze & draw distance (issue #441): the sky-side fog share rises so
	# the horizon band hazes with the air, and the aerial-perspective +
	# sun-scatter knobs go live (day-driven in _update_day) — layered
	# distance without washing the near frame. Renderers that can't honor
	# a knob simply skip it; none of them error.
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = FOG_DAY
	env.fog_light_color = FOG_COL_DAY
	env.fog_sky_affect = 0.38
	env.fog_height = 2.0
	env.fog_height_density = 0.08
	env.fog_aerial_perspective = 0.58
	env.fog_sun_scatter = 0.22
	# Warm North-India grade: gentle contrast, slightly desaturated
	# palette, lifted warm shadows via a procedural 1-D grade (no LUT
	# asset needed). Renderers without color-correction support fall
	# back to the plain grade gracefully.
	# Issue #392: earthy base grade — the cheerful primaries die here.
	# The saturation/contrast are then day-driven in _update_day.
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.16
	env.adjustment_saturation = 0.76
	## Issue 164: 1-D grade recentered on the art-ref warm look —
	## shadows lifted toward cool-amber (not blue), highlights pinned
	## warm-white so noon reads golden rather than neutral.
	var grade := Gradient.new()
	grade.offsets = PackedFloat32Array([0.0, 0.28, 0.72, 1.0])
	grade.colors = PackedColorArray([
		Color(0.060, 0.052, 0.040), Color(0.33, 0.30, 0.25),
		Color(0.80, 0.76, 0.69), Color(1.0, 0.98, 0.94),
	])
	var grade_tex := GradientTexture1D.new()
	grade_tex.gradient = grade
	env.adjustment_color_correction = grade_tex
	world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	_build_clouds()

func _build_clouds() -> void:
	## Drifting puff layer: one MultiMesh of soft radial-gradient quads high
	## above the city; the whole layer rotates slowly so cover always moves.
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.85))
	grad.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.gradient = grad
	tex.width = 128
	tex.height = 128
	_cloud_mat = StandardMaterial3D.new()
	_cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cloud_mat.albedo_texture = tex
	_cloud_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cloud_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var puff := QuadMesh.new()
	puff.size = Vector2(46.0, 27.0)
	puff.material = _cloud_mat
	var flat := Basis(Vector3(1.0, 0.0, 0.0), PI / 2.0)
	var xfs: Array[Transform3D] = []
	for i in 48:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(40.0, WORLD * 0.75)
		xfs.append(Transform3D(flat.scaled(Vector3(
				_rng.randf_range(0.7, 1.8), _rng.randf_range(0.7, 1.4), 1.0)),
				Vector3(cos(a) * r, 88.0 + _rng.randf_range(-6.0, 10.0), sin(a) * r)))
	_cloud_layer = Node3D.new()
	add_child(_cloud_layer)
	var mmi := MeshTools.make_multimesh(puff, xfs)
	if mmi != null:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cloud_layer.add_child(mmi)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 40, 0)
	sun.light_energy = 1.0
	sun.light_color = SUN_DAY
	# Real-time sun shadows: two split bands (near actors + far buildings)
	# tuned so the web/mobile renderers stay smooth and skin never acnes.
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_max_distance = 120.0
	sun.directional_shadow_fade_start = 0.62
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 1.5
	add_child(sun)


# ---------------------------------------------------------------- city

func _build_city() -> void:
	# ground
	var ground_body := StaticBody3D.new()
	ground_body.position = Vector3(0, -0.5, 0)
	var ground_shape := CollisionShape3D.new()
	var ground_box := BoxShape3D.new()
	ground_box.size = Vector3(WORLD + 300, 1.0, WORLD + 300)
	ground_shape.shape = ground_box
	ground_body.add_child(ground_shape)
	var ground_mesh := _mesh_box(Vector3(WORLD + 300, 1.0, WORLD + 300), Color(0.44, 0.48, 0.42))
	ground_body.add_child(ground_mesh)
	add_child(ground_body)

	# roads — textured asphalt with lane wear, tiled sidewalks with curbs
	# and zebra crossings (one merged mesh); one shared asphalt material so
	# the whole network still darkens as rain soaks in
	_road_mat = RoadsScript.make_asphalt_material()
	# OSM CP plaza (issue #346 phase 2): the ring district carves the
	# axis-aligned grid out of the 3x3 block core around Connaught
	# Place and takes over — true-proportion Inner/Middle/Outer
	# circles from the phase-1 extract, procedural colonnades on the
	# new geometry. Traffic never spawns on the carved grid lines.
	_cp_masks = OsmCityScript.grid_masks(_block_center(5, 5))
	# OSM Chandni Chowk galis (issue #346 phase 3 slice 1): the old-city
	# market network carves the south-west 3x3 block core out of the
	# grid and takes over — true-proportion galis from the extract;
	# traffic never spawns on the carved grid lines.
	_osm_masks = _cp_masks + OsmChandniScript.grid_masks(
			_block_center(2, 7)) + OsmRajpathScript.grid_masks(
			_block_center(3, 3))
	TrafficScript.no_go = _osm_masks
	# OSM CP ring traffic + walker gating (issue #346 phase 2 slice 2):
	# a share of the fleet circulates the true-proportion rings; sidewalk
	# walkers gate at the plaza edge instead of crossing at curb height.
	TrafficScript.ring_roads = OsmCityScript.ring_lanes(_block_center(5, 5))
	PedestrianScript.plaza_masks = _osm_masks
	# Gali life A (issue #418): walker lanes on the real gali geometry —
	# the carved grid stops at the district mask, the galis carry
	# their own sidewalk flow.
	PedestrianScript.gali_lanes = OsmChandniScript.gali_walk_lanes(
			_block_center(2, 7))
	add_child(RoadsScript.build(WORLD, PITCH, ROAD, GRID + 1, _road_mat,
			_osm_masks))
	add_child(OsmCityScript.build_cp(_block_center(5, 5), _road_mat))
	add_child(OsmChandniScript.build_chandni(_block_center(2, 7),
			_road_mat))
	# Gali life B (issue #419) slice 2: the bazaar crawl — cycle and
	# e-rickshaws on the real gali lanes, gali speed, yielding to the
	# player on foot. Own node: the galis sit inside the traffic
	# carve-out, so the grid/ring fleet never runs here.
	_gali_ricks = GaliTrafficScript.new()
	_gali_ricks.name = "GaliRickshaws"
	_gali_ricks.setup(_block_center(2, 7))
	add_child(_gali_ricks)
	# OSM Kartavya Path axis (issue #346 phase 3 slice 2): the
	# ceremonial boulevard west of India Gate on the true extract
	# geometry — the ~820 m axis polyline at its real tilt plus the
	# Vijay Chowk footprint; traffic never spawns on the carved lines.
	add_child(OsmRajpathScript.build_rajpath(_block_center(3, 3),
			_road_mat))

	# street furniture (issue #69): bus-stop shelters on the sidewalks of
	# the major roads, speed bumps around Chandni Chowk and Connaught Place
	var furn := FurnitureScript.build(WORLD, PITCH, ROAD, GRID + 1)
	if furn.node != null:
		add_child(furn.node)
		LodScript.tier(furn.node, LodScript.MID)
	_speed_bumps = furn.bumps
	# Physics pass (issue #77): bus-stop shelters are solid — one box per
	# stop footprint (bench, posts and roof) so vehicles cannot drive
	# through the waiting bays on the sidewalk.
	if not furn.stops.is_empty():
		var stops := StaticBody3D.new()
		stops.name = "ShelterColliders"
		for stop in furn.stops:
			var xf: Transform3D = stop
			stops.add_child(_coll_box(Vector3(3.0, 2.7, 1.5),
					xf * Transform3D(Basis(),
					Vector3(0.4, RoadsScript.CURB_H + 1.35, -0.05))))
		add_child(stops)
	# Crowd life 2 (issue #217): register every shelter bay as a bench
	# idler anchor — two stand points per stop, just off the bench on the
	# road side, facing the road like waiting commuters.
	var bench_spots: Array = []
	for stop: Transform3D in furn.stops:
		for lx: float in [-0.5, 0.5]:
			bench_spots.append({
				"pos": stop * Vector3(lx, RoadsScript.CURB_H + 0.02, 0.42),
				"face": (stop.basis * Vector3(0.0, 0.0, -1.0)).normalized(),
			})
	if _peds != null and not bench_spots.is_empty():
		_peds.register_benches(bench_spots)

	# Delhi street dressing (issue #129): tangled overhead wiring on
	# concrete poles, yellow-black painted kerbs, thela produce carts
	# and a chai stall — the reference-driven Old Delhi street look.
	# Static LOD tiers (issue 167): renderer-side draw-distance culls —
	# street-level detail fades at 90 m, dressing/furniture at 160 m,
	# district buildings at 320 m (scripts/lod.gd). Landmarks, roads and
	# the sky deliberately stay untiered.
	_add_static(DressingScript.build(WORLD, PITCH, ROAD), LodScript.MID)
	# Delhi street-life dressing (issue #129 slice 2): two incidental
	# kerbside cows and a roadside shrine near the landmarks.
	_add_static(CityDressingScript.build(WORLD, PITCH, ROAD), LodScript.SMALL)
	# Delhi green + food layer (issue #129 slice 3): peepal/banyan avenue
	# trees, a halwai sweet-shop front, a dhaba corner and a temple gate.
	_add_static(DelhiDressing3Script.build(WORLD, PITCH, ROAD), LodScript.MID)
	# Interiors slice 3 geometry (issue #224): chemist shop + dhaba nook,
	# de-boxed vocabulary (chamfered prisms, lathe props, arc-shell roof).
	_add_static(Interiors3Script.build(WORLD, PITCH, ROAD), LodScript.MID)
	# Interiors slice 2 geometry (issue #206): kirana + paan shop +
	# bookstore, same de-boxed vocabulary (chamfered prisms, beveled
	# counters, lathe props, arc-shell awnings).
	_add_static(Interiors2Script.build(WORLD, PITCH, ROAD), LodScript.MID)
	# Bilingual signage (issue #131): Devanagari + English boards at
	# the bazaar, Purani Dilli, the thana and landmark approaches.
	_add_static(SignageScript.build(WORLD, PITCH, ROAD), LodScript.SMALL)
	# World object richness (issue #124): stall dressing, neon + hanging
	# shop signs, scooters, bicycles, crates, spice sacks, chai points.
	_add_static(ClutterScript.build(WORLD, PITCH, ROAD), LodScript.SMALL)

	# blocks — static visuals accumulate into per-district merged meshes
	for ix in range(GRID):
		for iz in range(GRID):
			# CP ring plaza (issue #346 phase 2): the 3x3 block core is
			# reserved for the OSM ring district — no grid-block content.
			if ix >= 4 and ix <= 6 and iz >= 4 and iz <= 6:
				continue
			# OSM Chandni Chowk (issue #346 phase 3 slice 1): the south-west
			# 3x3 core is the real old-city street network — no grid-block
			# content (the procedural Purani Dilli block is superseded by
			# the extract geometry).
			if ix >= 1 and ix <= 3 and iz >= 6 and iz <= 8:
				continue
			# OSM Kartavya Path (issue #346 phase 3 slice 2): the 3x1
			# strip west of India Gate is the real ceremonial boulevard —
			# no grid-block content (the corner park block is superseded
			# by the axis lawns, like Purani Dilli in slice 1).
			if ix >= 2 and ix <= 4 and iz == 3:
				continue
			_cur_district = _builder_for(ix, iz)
			var c := _block_center(ix, iz)
			if ix == 5 and iz == 3:
				_build_india_gate(c.x, c.z)
			elif ix == 3 and iz == 7:
				_build_purani_dilli(c.x, c.z)
			elif ix == 4 and iz == 7:
				_build_chandni_chowk(c.x, c.z)
			elif ix == 7 and iz == 5:
				_build_police_station(c.x, c.z)
			elif ix == 2 and iz == 8:
				_build_hauz_khas(c.x, c.z)
			elif ix == 9 and iz == 8:
				_build_yamuna_ghats(c.x, c.z)
			elif ix == 5 and iz == 0:
				pass  # railway station district — built by RailwayScript below
			elif ix == 8 and iz == 2:
				_build_park(c.x, c.z)
			elif ix == 9 and iz == 1:
				_build_victory_gate(c.x, c.z)
			elif ix == 1 and iz == 9:
				_build_lotus_dome(c.x, c.z)
			else:
				var n := _rng.randi_range(2, 4)
				for b in range(n):
					var w := _rng.randf_range(10.0, 24.0)
					var d := _rng.randf_range(10.0, 24.0)
					var h := _rng.randf_range(7.0, 33.0)
					var ox := _rng.randf_range(-1.0, 1.0) * (BLOCK - w) * 0.5
					var oz := _rng.randf_range(-1.0, 1.0) * (BLOCK - d) * 0.5
					var bpos := Vector3(c.x + ox, 0, c.z + oz)
					var base: Color = PALETTE[
							_rng.randi_range(0, PALETTE.size() - 1)]
					# Shopfronts face the street the hut leans toward.
					var outward := Vector3(signf(ox), 0.0, 0.0) \
							if absf(ox) > absf(oz) \
							else Vector3(0.0, 0.0, signf(oz))
					# Facade detail pass (issue #162): frames, balconies,
					# shutters, plaster variants — one deterministic roll per
					# building, replacing the bare _add_windows glazing pass.
					var fac := FacadesScript.dress_building(bpos,
							Vector3(w, h, d), outward, base)
					_add_building(bpos, Vector3(w, h, d), fac["plaster"])
					var panes: Array[Transform3D] = fac["panes"]
					_win_xfs.append_array(panes)
					var litp: Array[Transform3D] = fac["lit"]
					_win_lit_xfs.append_array(litp)
					var frames: Array[Transform3D] = fac["frames"]
					_frame_xfs.append_array(frames)
					var balconies: Array[Transform3D] = fac["balconies"]
					_balcony_xfs.append_array(balconies)
					var shutters: Array[Transform3D] = fac["shutters"]
					var arches: Array[Transform3D] = fac["arches"]
					_arch_xfs.append_array(arches)
					_shutter_xfs.append_array(shutters)
					var anim: Array[Transform3D] = fac["anim"]
					_anim_shutter_xfs.append_array(anim)
					var interiors: Array[Transform3D] = fac["interiors"]
					_interior_xfs.append_array(interiors)
					var trims: Array[Transform3D] = fac["trim"]
					_shoptrim_xfs.append_array(trims)
					if fac["skirt"]:
						# Street plinth: darker weathered band at the tower base.
						_dist_box(Vector3(w + 0.36, 2.1, d + 0.36),
								bpos + Vector3(0.0, 1.05, 0.0),
								FacadesScript.GRIME_SKIRT)
					# Delhi skyline dressing (issue #129 slice 2): rooftop
					# water tanks, wall AC units and satellite dishes.
					var decor := CityDressingScript.building_decor(c, bpos,
							Vector3(w, h, d))
					_tank_xfs.append_array(decor["tanks"])
					_ac_xfs.append_array(decor["acs"])
					_dish_xfs.append_array(decor["dishes"])
				_tree(Vector3(c.x - BLOCK / 2.0 + 2.0, 0, c.z - BLOCK / 2.0 + 2.0))

	_cur_district = null
	_build_metro(0.0, -WORLD / 2.0 + 4.0 * PITCH - BLOCK / 2.0)
	# Issue #98 part 2: the shuttle itself — train, twin station gates,
	# interior-cam ride. Signal-driven toasts keep the HUD informed.
	_metro = MetroScript.new()
	_metro.setup()
	add_child(_metro)
	_metro.arrived.connect(_on_metro_arrived)
	_metro.departed.connect(_on_metro_departed)

	# Railway station district (issue #133): terminal platforms, truss
	# canopy, porters, trolleys and a scene train that cycles in from
	# beyond the north edge. Toasts announce arrivals/departures.
	_railway = RailwayScript.new()
	_railway.setup(_block_center(5, 0))
	add_child(_railway)
	_railway.arrived.connect(
			func(): _show_toast("Passenger train arriving — New Delhi platform"))
	_railway.departed.connect(
			func(): _show_toast("Passenger train departing — stand clear"))
	_railway.counter_near.connect(
			func(): _show_toast("Tickets, platform 1 — Shalimar Express 12:05 next"))

	# Animal life (issue #208): three strays sunbathing and trotting
	# between the bazaar stall rows, plus a macaque troop holding the
	# station roof ledges — static sitters with the odd hop, no
	# aggression, fixed beats only.
	_wildlife = WildlifeScript.new()
	add_child(_wildlife)
	_wildlife.setup_dogs(_hawker_spots)
	_wildlife.setup_monkeys(_block_center(5, 0))

	# Commit: one merged mesh per district, one MultiMesh per repeated prop.
	for key in _districts:
		var node: MeshInstance3D = _districts[key].build_node()
		if node != null:
			add_child(node)
			LodScript.tier(node, LodScript.BIG)
	_commit_props()


func _add_static(node: Node3D, tier: float) -> void:
	## add_child + LOD tier in one call — every static dressing container
	## goes through here so none can silently ship without a cull distance.
	add_child(node)
	LodScript.tier(node, tier)


func _block_center(ix: int, iz: int) -> Vector3:
	## Roads, traffic, pedestrians, police, minimap and the metro all place
	## their lines at -W/2 + i*PITCH - BLOCK/2 (roads.gd build(), traffic/
	## pedestrian/police setup math). Blocks fill the gaps BETWEEN road
	## lines: block i sits midway between road i and road i+1, so its
	## 34 m footprint spans exactly [road_i + 6, road_{i+1} - 6] and never
	## touches asphalt (issue #67).
	return Vector3(-WORLD / 2.0 + ix * PITCH + ROAD / 2.0, 0.0,
			-WORLD / 2.0 + iz * PITCH + ROAD / 2.0)


func _builder_for(ix: int, iz: int) -> MeshTools:
	## Districts are 3x3 block tiles: 16 merged meshes cover the whole city.
	var key := Vector2i(int(ix / 3.0), int(iz / 3.0))
	if not _districts.has(key):
		_districts[key] = MeshTools.new()
	return _districts[key]


func _builder_at(p: Vector3) -> MeshTools:
	## Nearest-block index under the road-aligned block grid (see
	## _block_center): i = roundi((v + W/2 - ROAD/2) / PITCH).
	return _builder_for(
			clampi(roundi((p.x + WORLD / 2.0 - ROAD / 2.0) / PITCH), 0, GRID - 1),
			clampi(roundi((p.z + WORLD / 2.0 - ROAD / 2.0) / PITCH), 0, GRID - 1))


func _dist_box(size: Vector3, center: Vector3, color: Color) -> void:
	## Static colored box folded into the current district's merged mesh.
	if _cur_district == null:
		_cur_district = _builder_at(center)
	_cur_district.add_box(size, center, color)


func _commit_props() -> void:
	## Repeated props draw as one MultiMesh each: tree parts,
	## metro pillars and deck segments.
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.35
	trunk.bottom_radius = 0.5
	trunk.height = 2.6
	trunk.material = MeshTools.shared_material(Color(0.42, 0.29, 0.17))
	_add_mm(trunk, _tree_trunk_xfs)
	var crown := SphereMesh.new()
	crown.radius = 2.1
	crown.height = 3.4
	# Issue #392: dusty olive, not toy green — the saturated canopy was
	# the loudest cartoon tell in the after-capture review.
	crown.material = MeshTools.shared_material(Color(0.24, 0.36, 0.18))
	_add_mm(crown, _tree_crown_xfs)
	# Skyline dressing (issue #129 slice 2): merged prop meshes draw
	# once per transform like the tree parts above.
	_add_prop_mm(CityDressingScript.tank_mesh(), _tank_xfs)
	_add_prop_mm(CityDressingScript.ac_mesh(), _ac_xfs)
	_add_prop_mm(CityDressingScript.dish_mesh(), _dish_xfs)
	# Issue 293 bazaar-goods slice: one MultiMesh per produce kind for
	# the stall-top crates collected by _stall().
	for kind: String in _stall_crate_xfs:
		_add_prop_mm(_stall_crate_meshes[kind],
				_stall_crate_xfs[kind])
	var pillar := CylinderMesh.new()
	pillar.top_radius = 0.8
	pillar.bottom_radius = 1.0
	pillar.height = 12.0
	pillar.material = MeshTools.shared_material(Color(0.55, 0.58, 0.62))
	_add_mm(pillar, _pillar_xfs)
	# Pier capitals (issue #78): the pillar tops used to vanish into the
	# deck's shadow side, so from street level a lone column read as a
	# pole terminating mid-air against the buildings behind it. A wider
	# capital under each deck makes the joint read as carrying it.
	var cap := BoxMesh.new()
	cap.size = Vector3(2.2, 0.8, 2.2)
	cap.material = MeshTools.shared_material(Color(0.48, 0.51, 0.55))
	var cap_xfs: Array[Transform3D] = []
	for xf: Transform3D in _pillar_xfs:
		var o: Vector3 = xf.origin
		cap_xfs.append(Transform3D(Basis(), Vector3(o.x, 11.9, o.z)))
	_add_mm(cap, cap_xfs)
	var seg := BoxMesh.new()
	seg.size = Vector3(ROAD - 2.0, 1.2, 22.0)
	seg.material = MeshTools.shared_material(Color(0.32, 0.35, 0.42))
	_add_mm(seg, _metro_seg_xfs)
	# Physics pass (issue #77): repeated props get real collision too —
	# one StaticBody3D holding a box per tree trunk, metro pillar and
	# bazaar bunting pole, matched to the visual footprints, so neither
	# characters nor vehicles can phase through them anymore.
	var solid := StaticBody3D.new()
	solid.name = "PropColliders"
	for xf in _tree_trunk_xfs:
		solid.add_child(_coll_box(Vector3(0.9, 2.6, 0.9), xf))
	for xf in _pillar_xfs:
		solid.add_child(_coll_box(Vector3(1.8, 12.0, 1.8), xf))
	for pole in _bunt_pole_xfs:
		solid.add_child(_coll_box(Vector3(0.44, 6.2, 0.44), Transform3D(Basis(), pole)))
	if solid.get_child_count() > 0:
		add_child(solid)
	# Facade glazing: every tower window is one quad instance; a fixed
	# random subset carries the warm emissive material that glows at night.
	var glass := QuadMesh.new()
	glass.size = Vector2(1.5, 1.9)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.08, 0.11, 0.16)
	glass_mat.metallic = 0.5
	glass_mat.roughness = 0.25
	glass.material = glass_mat
	var glass_mm := _add_mm(glass, _win_xfs)
	var lit := QuadMesh.new()
	lit.size = Vector2(1.5, 1.9)
	_win_lit_mat = StandardMaterial3D.new()
	_win_lit_mat.albedo_color = Color(1.0, 0.87, 0.6)
	_win_lit_mat.emission_enabled = true
	_win_lit_mat.emission = Color(1.0, 0.82, 0.5)
	_win_lit_mat.emission_energy_multiplier = 0.0
	lit.material = _win_lit_mat
	var lit_mm := _add_mm(lit, _win_lit_xfs)
	# Panes are flat stickers on the wall: keep them out of the shadow map.
	for pane in [glass_mm, lit_mm]:
		if pane != null:
			pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Facade depth units (issue #162): one MultiMesh per family — frames
	# with sills and lintel ledges on every tower pane, concrete balconies
	# on a subset of towers, and hut shopfront trim with either a closed
	# corrugated shutter or an open dark recess.
	_add_prop_mm(FacadesScript.window_frame_mesh(), _frame_xfs)
	_add_prop_mm(FacadesScript.balcony_mesh(), _balcony_xfs)
	_add_prop_mm(FacadesScript.shopfront_trim_mesh(), _shoptrim_xfs)
	_add_prop_mm(FacadesScript.shopfront_arch_mesh(), _arch_xfs)
	var shutter_mm := MeshTools.make_multimesh(
			FacadesScript.shutter_mesh(), _shutter_xfs)
	if shutter_mm != null:
		add_child(shutter_mm)
	# Day/night shopfronts (issue #185): these shutters roll with the sun —
	# daily_life.gd drives the MultiMesh between a lintel slat and the
	# closed night panel.
	_anim_shutter_mm = MeshTools.make_multimesh(
			FacadesScript.shutter_mesh(), _anim_shutter_xfs)
	if _anim_shutter_mm != null:
		add_child(_anim_shutter_mm)
	var interior_mm := MeshTools.make_multimesh(
			FacadesScript.interior_mesh(), _interior_xfs)
	if interior_mm != null:
		add_child(interior_mm)


func _add_mm(mesh: PrimitiveMesh, xfs: Array[Transform3D]) -> MultiMeshInstance3D:
	var node := MeshTools.make_multimesh(mesh, xfs)
	if node != null:
		add_child(node)
	return node


func _add_prop_mm(mesh: ArrayMesh, xfs: Array[Transform3D]) -> void:
	## Multi-part prop meshes from the dressing modules: one MultiMesh,
	## no colliders (tanks sit on roofs, ACs/dishes mount well above
	## head height).
	if xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)


func _coll_box(size: Vector3, xf: Transform3D) -> CollisionShape3D:
	## One box collision shape at `xf` — the solid half of a repeated
	## prop (issue #77). Shapes share one parent StaticBody3D so the
	## broadphase sees a single body per prop family.
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	col.transform = xf
	return col


func _add_building(pos: Vector3, size: Vector3, color: Color) -> void:
	## Issue #235 de-box: block-scale masses become chamfered prisms with
	## cornice ledges, roof parapets and stepped setbacks — never a bare
	## 90-degree box. Collision stays a plain box (chamfers stay under
	## 1 m, far below gameplay tolerances).
	var body := StaticBody3D.new()
	body.position = pos
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = size.y / 2.0
	body.add_child(shape)
	add_child(body)
	_debox_mass(pos, size, color)


func _debox_mass(pos: Vector3, size: Vector3, color: Color) -> void:
	## Chamfered-prism mass vocabulary (issue #235). Small props (huts,
	## gate posts) stay plain boxes — the street-furniture vocabulary
	## wave owns those (#236). Everything block-scale climbs in chamfered
	## steps: tall towers (>= 21 m) break into shrinking setback prisms,
	## every tower roofline wears a parapet band, and towers >= 12 m get
	## a ground-floor cornice ledge over the shopfront line.
	if size.y < 9.0 and (size.x < 6.0 or size.z < 6.0):
		_dist_box(size, pos + Vector3(0.0, size.y * 0.5, 0.0), color)
		return
	var b := _cur_district if _cur_district != null else _builder_at(pos)
	var band := color.darkened(0.12)
	var chamfer := minf(0.9, minf(size.x, size.z) * 0.22)
	# Stepped setbacks: >= 30 m climbs in three prisms, >= 21 m in two;
	# each step pulls the footprint in 18% so silhouettes taper.
	var cuts := PackedFloat32Array()
	if size.y >= 30.0:
		cuts = PackedFloat32Array([0.45, 0.78])
	elif size.y >= 21.0:
		cuts = PackedFloat32Array([0.62])
	var y := 0.0
	var step := 0
	while true:
		var seg_top := size.y if step >= cuts.size() else size.y * cuts[step]
		var shrink := 1.0 - 0.18 * float(step)
		var hw := size.x * 0.5 * shrink
		var hd := size.z * 0.5 * shrink
		var c := minf(chamfer, minf(hw, hd) * 0.45)
		b.add_prism(MeshTools.chamfer_footprint(hw, hd, c),
				Vector3(pos.x, 0.0, pos.z), y, seg_top, color)
		if step > 0:
			# Setback shoulder: a wide shallow ledge where the mass
			# steps in — the classic terrace cornice.
			var pw := size.x * 0.5 * (shrink + 0.18) + 0.30
			var pd := size.z * 0.5 * (shrink + 0.18) + 0.30
			b.add_prism(MeshTools.chamfer_footprint(pw, pd, chamfer),
					Vector3(pos.x, 0.0, pos.z), y - 0.42, y + 0.08, band)
		y = seg_top
		step += 1
		if y >= size.y - 0.01:
			break
	# Roofline parapet: a slightly wider band just under the roof hides
	# the flat cap edge and reads as a raised parapet wall.
	var top_shrink := 1.0 - 0.18 * float(step - 1)
	b.add_prism(MeshTools.chamfer_footprint(
			size.x * 0.5 * top_shrink + 0.42,
			size.z * 0.5 * top_shrink + 0.42, chamfer),
			Vector3(pos.x, 0.0, pos.z), size.y - 0.75, size.y + 0.15, band)
	# Ground-floor cornice ledge over the shopfront line.
	if size.y >= 12.0:
		b.add_prism(MeshTools.chamfer_footprint(
				size.x * 0.5 + 0.34, size.z * 0.5 + 0.34, chamfer),
				Vector3(pos.x, 0.0, pos.z), 4.35, 4.85, band)


func _mesh_box(size: Vector3, color: Color, offset := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	bm.material = mat
	m.mesh = bm
	m.position = offset
	return m



func _tree(pos: Vector3) -> void:
	## Trees are repeated props: collected here, drawn later as two
	## MultiMeshes (trunks + crowns) in _commit_props().
	_tree_trunk_xfs.append(Transform3D(Basis(), pos + Vector3(0, 1.3, 0)))
	_tree_crown_xfs.append(Transform3D(Basis(), pos + Vector3(0, 4.1, 0)))


func _grass(pos: Vector3) -> void:
	_dist_box(Vector3(BLOCK - 2.0, 0.06, BLOCK - 2.0), pos + Vector3(0, 0.1, 0), Color(0.24, 0.48, 0.25))


func _build_india_gate(x: float, z: float) -> void:
	_grass(Vector3(x, 0, z))
	var stone := Color(0.54, 0.45, 0.33)
	_add_building(Vector3(x - 6.0, 0, z), Vector3(3.0, 16.0, 5.0), stone)
	_add_building(Vector3(x + 6.0, 0, z), Vector3(3.0, 16.0, 5.0), stone)
	_dist_box(Vector3(16.0, 4.0, 5.0), Vector3(x, 16.5, z), stone)
	_tree(Vector3(x - 12, 0, z - 12))
	_tree(Vector3(x + 12, 0, z + 12))


func _monument_root(name: String) -> Node3D:
	## Landmark-scale geometry rides an UNTIERED node: districts cull at
	## 320 m (LodScript.BIG) but skyline monuments must read from across
	## the 506 m map (issue #204), so they never take a visibility range.
	var root := Node3D.new()
	root.name = name
	add_child(root)
	return root


func _floodlight(pos: Vector3, range_m: float) -> void:
	## Warm ground uplight for the monuments — energy rides the same dusk
	## curve as the street lamps (see _update_day), so night falls on the
	## whole city at once.
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = Color(1.0, 0.82, 0.55)
	light.omni_range = range_m
	light.light_energy = 0.0
	add_child(light)
	_flood_lights.append(light)


func _glow_material(albedo: Color, emission: Color) -> StandardMaterial3D:
	## Floodlit accent (crest lantern / lotus bud): emissive material whose
	## energy follows the dusk curve via _glow_mats.
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.emission_enabled = true
	m.emission = emission
	m.emission_energy_multiplier = 0.0
	_glow_mats.append(m)
	return m


func _build_victory_gate(x: float, z: float) -> void:
	## Triumphal-arch roundabout (issue #204): a chamfered-plism victory
	## gate on a planted traffic island — lathes, beveled prisms and a
	## voussoil archivolt, no bare boxes (de-box directive). The arch
	## opening stays collision-free so autos can drive through it.
	_grass(Vector3(x, 0, z))
	var b := MeshTools.new()
	var pave := Color(0.58, 0.56, 0.50)
	var stone := Color(0.82, 0.76, 0.62)
	var trim := Color(0.66, 0.58, 0.44)
	# Roundabout island: paved ring, planted crown, stepped plinth.
	b.add_lathe(PackedVector2Array([Vector2(13.0, 0.05), Vector2(13.0, 0.28), Vector2(0.0, 0.28)]),
			Vector3(x, 0, z), pave, MeshTools.FINISH_MATTE, 26)
	b.add_lathe(PackedVector2Array([Vector2(9.5, 0.28), Vector2(9.5, 0.55), Vector2(0.0, 0.55)]),
			Vector3(x, 0, z), Color(0.20, 0.48, 0.22), MeshTools.FINISH_MATTE, 22)
	b.add_lathe(PackedVector2Array([Vector2(6.8, 0.55), Vector2(6.2, 1.05), Vector2(5.4, 1.05)]),
			Vector3(x, 0, z), stone, MeshTools.FINISH_MATTE, 14)
	# Piers: tapered octagonal lathes (chamfered columns, not boxes).
	for side in [-1.0, 1.0]:
		b.add_lathe(PackedVector2Array([Vector2(2.3, 0.0), Vector2(2.05, 9.0), Vector2(2.25, 12.6),
					Vector2(2.75, 14.2)]), Vector3(x + side * 6.2, 1.05, z), stone,
				MeshTools.FINISH_MATTE, 8)
		b.add_lathe(PackedVector2Array([Vector2(2.9, 0.0), Vector2(2.9, 0.35), Vector2(2.3, 0.55)]),
				Vector3(x + side * 6.2, 1.05, z), trim, MeshTools.FINISH_MATTE, 8)
	# Voussoil archivolt: 9 beveled segments chained along the semicircle
	# (radius 5.0, springing from the pier tops), crown touching the
	# entablature. Faceted stone — the PS2-era arch read.
	var segs := 9
	for k in range(segs):
		var ang := PI * float(k + 0.5) / float(segs)
		var cx := x + cos(ang) * 5.0 * -1.0
		var cy := 9.7 + sin(ang) * 5.0
		b.add_bev_box(Vector3(2.35, 1.25, 4.6),
				Vector3(cx, cy, z), 0.22, stone, ang)
	# Entablature + stepped attic + inscription band.
	b.add_bev_box(Vector3(16.6, 2.6, 5.2), Vector3(x, 15.6, z), 0.35, stone)
	b.add_bev_box(Vector3(16.6, 0.55, 5.6), Vector3(x, 17.15, z), 0.2, trim)
	b.add_bev_box(Vector3(11.5, 4.2, 4.4), Vector3(x, 19.5, z), 0.35, stone)
	b.add_bev_box(Vector3(8.4, 1.5, 0.35), Vector3(x, 19.5, z + 2.2), 0.15, trim)
	# Crest lantern: small ribbed lathe finial on the attic.
	b.add_lathe(PackedVector2Array([Vector2(1.7, 0.0), Vector2(1.35, 1.1), Vector2(1.85, 1.8),
				Vector2(1.25, 2.5), Vector2(0.45, 3.0)]), Vector3(x, 21.6, z), stone,
			MeshTools.FINISH_MATTE, 8)
	var root := _monument_root("VictoryGateMonument")
	root.add_child(b.build_node())
	# Emissive crown lantern — the night beacon you navigate by.
	var orb := MeshInstance3D.new()
	var orbm := SphereMesh.new()
	orbm.radius = 0.62
	orbm.height = 1.24
	orbm.material = _glow_material(Color(1.0, 0.9, 0.7),
			Color(1.0, 0.72, 0.38))
	orb.mesh = orbm
	orb.position = Vector3(x, 25.05, z)
	root.add_child(orb)
	# Collision: piers + entablature/attic mass. Arch opening stays clear.
	var body := StaticBody3D.new()
	for side in [-1.0, 1.0]:
		var pier := CollisionShape3D.new()
		var pbox := BoxShape3D.new()
		pbox.size = Vector3(4.6, 14.2, 4.6)
		pier.shape = pbox
		pier.position = Vector3(x + side * 6.2, 8.15, z)
		body.add_child(pier)
	var cap := CollisionShape3D.new()
	var cbox := BoxShape3D.new()
	cbox.size = Vector3(16.6, 8.1, 5.2)
	cap.shape = cbox
	cap.position = Vector3(x, 17.7, z)
	body.add_child(cap)
	root.add_child(body)
	# Floodlights at the four pier corners.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_floodlight(Vector3(x + sx * 8.6, 0.5, z + sz * 3.9), 34.0)
	_tree(Vector3(x - 15, 0, z - 15))
	_tree(Vector3(x + 15, 0, z + 15))
	print("[landmarks] victory-gate tris=%d" % b.tris)


func _build_lotus_dome(x: float, z: float) -> void:
	## Lotus-inspired ribbed dome on a park plaza (issue #204): 14
	## faceted petal chains rising from an octagonal drum to a glowing
	## bud finial. Beveled slabs on a meridian curve — ribbed by
	## construction, PS2-facet read, no bare boxes anywhere.
	_grass(Vector3(x, 0, z))
	var b := MeshTools.new()
	var pave := Color(0.60, 0.57, 0.51)
	var stone := Color(0.90, 0.84, 0.70)
	var trim := Color(0.70, 0.62, 0.48)
	# Plaza disk + ring band.
	b.add_lathe(PackedVector2Array([Vector2(14.0, 0.05), Vector2(14.0, 0.26), Vector2(0.0, 0.26)]),
			Vector3(x, 0, z), pave, MeshTools.FINISH_MATTE, 28)
	b.add_lathe(PackedVector2Array([Vector2(14.0, 0.26), Vector2(12.0, 0.26), Vector2(12.0, 0.5),
				Vector2(0.0, 0.5)]), Vector3(x, 0, z), trim, MeshTools.FINISH_MATTE, 28)
	# Stepped pedestal + ribbed octagonal drum.
	b.add_lathe(PackedVector2Array([Vector2(8.2, 0.5), Vector2(7.6, 1.1), Vector2(0.0, 1.1)]),
			Vector3(x, 0, z), stone, MeshTools.FINISH_MATTE, 16)
	b.add_lathe(PackedVector2Array([Vector2(6.4, 1.1), Vector2(6.1, 2.3), Vector2(6.5, 5.8),
				Vector2(5.6, 7.0)]), Vector3(x, 0, z), stone, MeshTools.FINISH_MATTE, 8)
	# Petal chains: 14 petals x 7 tapering beveled slabs along a meridian
	# that lifts from the drum rim (r 5.9, y 7.2) to the crown (y 18.4).
	var petals := 14
	var steps := 7
	for p in range(petals):
		var yaw := TAU * float(p) / float(petals)
		for k in range(steps):
			var t := (float(k) + 0.5) / float(steps)
			var elev := deg_to_rad(74.0 * t)
			var rad := 5.9 * cos(elev) * (1.0 - 0.06 * t)
			var py := 7.2 + 11.2 * sin(elev)
			var wdt := 2.7 * (1.0 - 0.72 * t)
			var pos := Vector3(x + cos(yaw) * rad, py, z + sin(yaw) * rad)
			b.add_bev_box(Vector3(1.35, wdt, 1.35), pos,
					clampf(0.16 * wdt, 0.06, 0.3),
				stone if (p + k) % 2 == 0 else trim, yaw)
	# Petal rim tips curling out at the drum line.
	for p in range(petals):
		var yaw := TAU * float(p) / float(petals)
		b.add_lathe(PackedVector2Array([Vector2(0.55, 0.0), Vector2(0.4, 0.7), Vector2(0.0, 0.9)]),
				Vector3(x + cos(yaw) * 6.35, 7.1, z + sin(yaw) * 6.35),
				trim, MeshTools.FINISH_MATTE, 6)
	var root := _monument_root("LotusCourtMonument")
	root.add_child(b.build_node())
	# Glowing bud finial at the crown.
	var bud := MeshInstance3D.new()
	var budm := SphereMesh.new()
	budm.radius = 0.78
	budm.height = 2.3
	budm.material = _glow_material(Color(1.0, 0.92, 0.78),
			Color(1.0, 0.66, 0.3))
	bud.mesh = budm
	bud.position = Vector3(x, 19.3, z)
	root.add_child(bud)
	# Collision: the drum blocks; petals overhang above reach height.
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 6.8
	cyl.height = 7.0
	col.shape = cyl
	col.position = Vector3(x, 4.5, z)
	body.add_child(col)
	root.add_child(body)
	# Floodlights ringing the drum.
	for p in range(4):
		var a := TAU * float(p) / 4.0 + PI * 0.25
		_floodlight(Vector3(x + cos(a) * 8.0, 0.5, z + sin(a) * 8.0), 30.0)
	_tree(Vector3(x - 16, 0, z + 12))
	_tree(Vector3(x + 16, 0, z - 12))
	print("[landmarks] lotus-court tris=%d" % b.tris)


func _build_purani_dilli(x: float, z: float) -> void:
	_grass(Vector3(x, 0, z))
	var red := Color(0.61, 0.24, 0.18)
	_add_building(Vector3(x, 0, z - BLOCK / 2.0 + 2.0), Vector3(BLOCK - 4.0, 9.0, 3.0), red)
	_add_building(Vector3(x, 0, z), Vector3(12.0, 12.0, 12.0), red)
	var dbm := CylinderMesh.new()
	dbm.top_radius = 3.4
	dbm.bottom_radius = 4.2
	dbm.height = 2.2
	_cur_district.add_mesh(dbm, Transform3D(Basis(), Vector3(x, 13.1, z)), Color(0.85, 0.78, 0.66))
	var dm := SphereMesh.new()
	dm.radius = 3.4
	dm.height = 8.5
	_cur_district.add_mesh(dm,
			Transform3D(Basis().scaled(Vector3(1, 1.25, 1)), Vector3(x, 15.2, z)),
			Color(0.95, 0.92, 0.82))


const AWNINGS := [
	[Color(0.95, 0.45, 0.12), Color(0.94, 0.92, 0.88)],
	[Color(0.12, 0.55, 0.55), Color(0.95, 0.90, 0.80)],
	[Color(0.85, 0.20, 0.45), Color(0.95, 0.85, 0.25)],
	[Color(0.20, 0.55, 0.20), Color(0.90, 0.88, 0.84)],
	[Color(0.95, 0.70, 0.15), Color(0.30, 0.50, 0.80)],
	[Color(0.60, 0.25, 0.60), Color(0.94, 0.92, 0.88)],
]

func _build_chandni_chowk(x: float, z: float) -> void:
	## Bazaar district: the block's inner street becomes a market lane —
	## a signature red gate at the south entry, stalls with striped
	## awnings and bunting on both sides, shop rows behind them, and a
	## pedestrian crowd zone (pedestrians.gd) filling it with shoppers.
	_dist_box(Vector3(BLOCK - 2.0, 0.06, BLOCK - 2.0), Vector3(x, 0.07, z),
			Color(0.71, 0.62, 0.48))
	var street := x + 6.0
	var gate_z := z - 15.0
	var red := Color(0.60, 0.25, 0.15)
	var cream := Color(0.93, 0.88, 0.76)
	_add_building(Vector3(street - 7.5, 0, gate_z), Vector3(2.6, 10.0, 2.6), red)
	_add_building(Vector3(street + 7.5, 0, gate_z), Vector3(2.6, 10.0, 2.6), red)
	_dist_box(Vector3(16.6, 2.6, 2.8), Vector3(street, 10.8, gate_z), red)
	_dist_box(Vector3(16.6, 0.5, 2.9), Vector3(street, 9.5, gate_z), cream)
	for fx in [-6.0, 0.0, 6.0]:
		_dist_box(Vector3(0.7, 1.1, 0.7), Vector3(street + fx, 12.6, gate_z), cream)
	# Gali life A (issue #418): the stall rows are re-seated onto the
	# real OSM gali polylines (osm_chandni.gd stall anchors) — this
	# procedural approach lane keeps its gate, shop rows and bunting
	# but carries no stall counters of its own.
	_add_building(Vector3(x - 11.5, 0, z - 8.0), Vector3(11.0, 7.0, 16.0), Color(0.82, 0.66, 0.45))
	_dist_box(Vector3(11.4, 0.7, 16.4), Vector3(x - 11.5, 5.6, z - 8.0), cream)
	_add_building(Vector3(x - 9.0, 0, z + 14.5), Vector3(16.0, 5.5, 5.0), Color(0.75, 0.55, 0.35))
	_dist_box(Vector3(16.4, 0.6, 5.4), Vector3(x - 9.0, 4.4, z + 14.5), cream)
	for bz in [z - 11.5, z - 4.0]:
		_bunting(street, bz)
	# Street behaviors (issue #207 + #418): stall vendors stand at the
	# seated gali stall anchors, hawking across the real streets.
	if _peds != null:
		_peds.station_hawkers(OsmChandniScript.hawker_spots(
				_block_center(2, 7)))


func _stall(pos: Vector3, face: float, idx: int) -> void:
	## One bazaar stall: solid counter, striped awning on poles, crates of
	## goods. `face` is +1/-1 — the direction the stall faces (toward the
	## market street).
	_hawker_spots.append({"pos": pos, "face": face})
	var woods := [Color(0.55, 0.40, 0.26), Color(0.48, 0.34, 0.22), Color(0.60, 0.44, 0.28)]
	_add_building(pos, Vector3(2.6, 2.2, 4.2), woods[idx % 3])
	var ax := pos.x + 0.6 * face
	var pair: Array = AWNINGS[idx % AWNINGS.size()]
	_dist_box(Vector3(3.4, 0.28, 2.5), Vector3(ax, 5.6, pos.z - 1.25), pair[0])
	_dist_box(Vector3(3.4, 0.28, 2.5), Vector3(ax, 5.6, pos.z + 1.25), pair[1])
	for side in [-2.2, 2.2]:
		_dist_box(Vector3(0.22, 5.6, 0.22), Vector3(ax, 2.8, pos.z + side),
				Color(0.35, 0.25, 0.16))
	# Issue 293 bazaar-goods slice: stall-top goods swap from flat fruit
	# slabs to the KayKit Restaurant Bits CC0 produce stacks already
	# vendored for the kerb clusters (assets/props/marketgoods/,
	# LICENSES.md), through the proven world_clutter loader. One
	# deterministic stall -> kind map ((idx * 2 + g) % 5); the flat
	# slabs stay as the automatic fallback if a glTF ever fails to
	# load. Committed as one MultiMesh per kind in _commit_props() —
	# no colliders, same as the slabs they replace (the solid counter
	# box already collides).
	var kinds := ["carrots", "onions", "potatoes", "tomatoes", "lettuce"]
	var fruit := [Color(0.95, 0.55, 0.10), Color(0.25, 0.65, 0.25), Color(0.90, 0.20, 0.20), Color(0.95, 0.85, 0.30)]
	for g in range(2):
		var kind: String = kinds[(idx * 2 + g) % 5]
		if not _stall_crate_meshes.has(kind):
			_stall_crate_meshes[kind] = ClutterScript._kaykit_stack(
					"res://assets/props/marketgoods/crate_%s.gltf" % kind)
		var gz := pos.z + (1.0 if g == 0 else -1.0)
		if _stall_crate_meshes[kind] != null:
			if not _stall_crate_xfs.has(kind):
				_stall_crate_xfs[kind] = [] as Array[Transform3D]
			var yaw := 0.15 * face + (0.10 if g == 0 else -0.10)
			var b := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * 1.25)
			(_stall_crate_xfs[kind] as Array[Transform3D]).append(
					Transform3D(b, Vector3(pos.x, 2.2, gz)))
		else:
			_dist_box(Vector3(1.1, 1.0, 1.3), Vector3(pos.x, 2.75, gz),
					fruit[(idx + g) % 4])


func _bunting(street: float, bz: float) -> void:
	## Festival flags strung across the market lane, hung between two
	## poles with a gentle sag. Poles stand at ±6.0 from the lane axis —
	## inboard of the stall awnings (which reach street∓6.7) so no pole
	## or flag card intersects a stall frame (issue #103).
	for side in [-6.0, 6.0]:
		var pole := Vector3(street + side, 3.1, bz)
		_dist_box(Vector3(0.2, 6.2, 0.2), pole, Color(0.30, 0.22, 0.15))
		_bunt_pole_xfs.append(pole)
	var cols := [Color(0.95, 0.45, 0.12), Color(0.85, 0.20, 0.45), Color(0.20, 0.60, 0.25),
		Color(0.95, 0.85, 0.25), Color(0.25, 0.55, 0.90)]
	for f in range(9):
		var t := (f + 1) / 10.0
		var fy := 6.1 - sin(PI * t) * 0.7
		_dist_box(Vector3(0.55, 0.7, 0.14), Vector3(street - 6.0 + 12.0 * t, fy, bz),
				cols[f % 5])


func _build_park(x: float, z: float) -> void:
	_grass(Vector3(x, 0, z))
	## Keep the respawn clearing free of trunks (see _build_landmarks:
	## parks respawn at block center + z+12) — nobody spawns inside a
	## tree once trunks are solid (issue #77).
	var keep_out := Vector2(x, z + 12.0)
	for t in range(7):
		var p := Vector2(x + _rng.randf_range(-13, 13), z + _rng.randf_range(-13, 13))
		if p.distance_to(keep_out) < 3.5:
			continue
		_tree(Vector3(p.x, 0, p.y))


func _build_police_station(x: float, z: float) -> void:
	## Thana on a full block: white hall with a navy band, entrance canopy,
	## a watch tower with red/blue beacons. Busted players respawn here.
	_dist_box(Vector3(BLOCK - 6.0, 0.06, BLOCK - 6.0), Vector3(x, 0.09, z), Color(0.60, 0.61, 0.64))
	var white := Color(0.92, 0.93, 0.95)
	var navy := Color(0.10, 0.16, 0.35)
	_add_building(Vector3(x, 0, z - 7.0), Vector3(20.0, 8.0, 9.0), white)
	_dist_box(Vector3(20.4, 1.1, 9.4), Vector3(x, 6.2, z - 7.0), navy)
	_dist_box(Vector3(9.0, 0.5, 5.0), Vector3(x, 4.6, z - 1.2), navy)
	for s in [-4.4, 0.0, 4.4]:
		_dist_box(Vector3(0.45, 4.6, 0.45), Vector3(x + s, 2.3, z + 1.2), white)
	_add_building(Vector3(x + 9.0, 0, z - 9.0), Vector3(3.2, 12.0, 3.2), navy)
	_dist_box(Vector3(0.9, 0.9, 0.9), Vector3(x + 8.4, 12.45, z - 9.0), Color(0.95, 0.08, 0.12))
	_dist_box(Vector3(0.9, 0.9, 0.9), Vector3(x + 9.6, 12.45, z - 9.0), Color(0.10, 0.30, 0.98))


func _build_hauz_khas(x: float, z: float) -> void:
	## Lake district (issue #97): a royal tank ringed by domed tomb
	## pavilions and broken pillars, with a cafe strip on the north edge.
	## Landmark respawn is on the east rim, clear of the water.
	_grass(Vector3(x, 0, z))
	var lake := Vector3(x, 0, z + 3.0)
	var bank := CylinderMesh.new()
	bank.top_radius = 12.6
	bank.bottom_radius = 12.6
	bank.height = 0.12
	_cur_district.add_mesh(bank, Transform3D(Basis(),
			lake + Vector3(0, 0.10, 0)), Color(0.62, 0.55, 0.40))
	var water := CylinderMesh.new()
	water.top_radius = 11.8
	water.bottom_radius = 11.8
	water.height = 0.1
	_cur_district.add_mesh(water, Transform3D(Basis(),
			lake + Vector3(0, 0.16, 0)), Color(0.13, 0.35, 0.38))
	var stone := Color(0.72, 0.66, 0.55)
	var cream := Color(0.93, 0.88, 0.74)
	for deg in [150.0, 180.0, 210.0]:
		var a := deg_to_rad(deg)
		var pav := lake + Vector3(cos(a) * 13.8, 0, sin(a) * 13.8)
		_add_building(pav, Vector3(4.2, 3.4, 4.2), stone)
		var drum := CylinderMesh.new()
		drum.top_radius = 1.9
		drum.bottom_radius = 1.9
		drum.height = 0.8
		_cur_district.add_mesh(drum, Transform3D(Basis(),
				pav + Vector3(0, 3.8, 0)), stone)
		var dome := SphereMesh.new()
		dome.radius = 1.9
		dome.height = 5.2
		_cur_district.add_mesh(dome,
				Transform3D(Basis().scaled(Vector3(1, 1.1, 1)),
				pav + Vector3(0, 4.4, 0)), cream)
	for stub in [
		[Vector3(x - 7.0, 0, z + 7.0), 1.1],
		[Vector3(x - 16.0, 0, z - 5.0), 1.6],
		[Vector3(x + 14.5, 0, z + 9.0), 0.9],
		[Vector3(x - 9.0, 0, z - 8.0), 2.1],
	]:
		_add_building(stub[0], Vector3(0.8, stub[1], 0.8), stone)
	var cafe_cols := [Color(0.86, 0.62, 0.44), Color(0.62, 0.71, 0.78),
			Color(0.85, 0.56, 0.42)]
	for i in 3:
		var cx := x + (i - 1) * 10.0
		_add_building(Vector3(cx, 0, z - 12.5), Vector3(6.0, 3.4, 4.4), cafe_cols[i])
		var pair: Array = AWNINGS[i]
		_dist_box(Vector3(6.4, 0.3, 1.6), Vector3(cx, 3.6, z - 11.2), pair[0])
		_dist_box(Vector3(6.4, 0.3, 1.6), Vector3(cx, 3.6, z - 9.6), pair[1])
		_dist_box(Vector3(1.8, 0.8, 0.2), Vector3(cx, 4.0, z - 14.6), pair[1])
	_tree(Vector3(x - 15.0, 0, z + 14.0))
	_tree(Vector3(x + 15.0, 0, z - 14.0))
	_tree(Vector3(x - 16.0, 0, z - 9.0))


func _build_yamuna_ghats(x: float, z: float) -> void:
	## Riverfront district (issue #97): broad ghat steps descending east
	## into the water, moored wooden boats, parasols, a shrine at the head
	## of the steps and a footbridge over the south end.
	_dist_box(Vector3(BLOCK - 2.0, 0.06, BLOCK - 2.0), Vector3(x, 0.09, z),
			Color(0.66, 0.60, 0.50))
	_dist_box(Vector3(24.0, 0.1, 30.0), Vector3(x + 5.0, 0.1, z),
			Color(0.28, 0.40, 0.50))
	var step_cols := [Color(0.78, 0.72, 0.60), Color(0.78, 0.72, 0.60),
			Color(0.70, 0.66, 0.56), Color(0.70, 0.66, 0.56)]
	var step_h := [1.2, 0.9, 0.6, 0.3]
	for i in 4:
		_add_building(Vector3(x - 11.0 + i * 3.4, 0, z),
				Vector3(3.4, step_h[i], 26.0), step_cols[i])
	_add_building(Vector3(x - 14.3, 0, z - 10.0), Vector3(3.0, 2.8, 3.0),
			Color(0.85, 0.55, 0.25))
	var sd := SphereMesh.new()
	sd.radius = 1.3
	sd.height = 3.4
	_cur_district.add_mesh(sd, Transform3D(Basis().scaled(Vector3(1, 0.9, 1)),
			Vector3(x - 14.3, 3.1, z - 10.0)), Color(0.93, 0.88, 0.74))
	_dist_box(Vector3(0.1, 3.2, 0.1), Vector3(x - 14.3, 1.6, z - 8.2),
			Color(0.35, 0.25, 0.15))
	_dist_box(Vector3(0.9, 0.5, 0.06), Vector3(x - 13.8, 2.95, z - 8.2),
			Color(0.95, 0.55, 0.15))
	for pd in [
		[Vector3(x - 14.0, 0, z + 5.0), Color(0.85, 0.25, 0.45)],
		[Vector3(x - 14.0, 0, z + 9.0), Color(0.15, 0.55, 0.55)],
		[Vector3(x - 12.0, 0, z + 1.0), Color(0.95, 0.55, 0.15)],
	]:
		_dist_box(Vector3(0.12, 2.3, 0.12),
				pd[0] + Vector3(0, 1.15, 0), Color(0.35, 0.25, 0.15))
		var disc := CylinderMesh.new()
		disc.top_radius = 1.4
		disc.bottom_radius = 1.4
		disc.height = 0.16
		_cur_district.add_mesh(disc, Transform3D(Basis(),
				pd[0] + Vector3(0, 2.32, 0)), pd[1])
	var boat_cols := [Color(0.50, 0.36, 0.22), Color(0.55, 0.30, 0.18),
			Color(0.45, 0.32, 0.20)]
	var boat_at := [[Vector3(x + 4.0, 0.4, z - 6.0), 0.3],
			[Vector3(x + 9.0, 0.4, z + 4.0), -0.2],
			[Vector3(x + 13.5, 0.4, z - 1.0), 0.7]]
	for i in boat_at.size():
		var at: Vector3 = boat_at[i][0]
		var ang: float = boat_at[i][1]
		var bas := Basis(Vector3.UP, ang)
		var hull := BoxMesh.new()
		hull.size = Vector3(1.6, 0.5, 5.2)
		_cur_district.add_mesh(hull, Transform3D(bas, at), boat_cols[i])
		var bow := BoxMesh.new()
		bow.size = Vector3(1.2, 0.42, 1.2)
		_cur_district.add_mesh(bow,
				Transform3D(Basis(Vector3.UP, ang + PI / 4.0),
				at + bas * Vector3(0, 0.04, 2.9)), boat_cols[i])
		var bench := BoxMesh.new()
		bench.size = Vector3(1.5, 0.15, 0.5)
		_cur_district.add_mesh(bench,
				Transform3D(bas, at + bas * Vector3(0, 0.32, 0.6)),
				Color(0.60, 0.45, 0.28))
	_add_building(Vector3(x + 1.0, 0, z + 12.0), Vector3(0.8, 3.3, 0.8),
			Color(0.72, 0.66, 0.55))
	_add_building(Vector3(x + 13.0, 0, z + 12.0), Vector3(0.8, 3.3, 0.8),
			Color(0.72, 0.66, 0.55))
	_dist_box(Vector3(16.0, 0.4, 2.6), Vector3(x + 7.0, 3.3, z + 12.0),
			Color(0.55, 0.40, 0.26))
	_dist_box(Vector3(16.0, 0.5, 0.12), Vector3(x + 7.0, 4.05, z + 10.75),
			Color(0.35, 0.25, 0.15))
	_dist_box(Vector3(16.0, 0.5, 0.12), Vector3(x + 7.0, 4.05, z + 13.25),
			Color(0.35, 0.25, 0.15))
	_tree(Vector3(x - 15.5, 0, z + 14.0))
	_tree(Vector3(x - 15.5, 0, z - 14.0))


func _build_metro(x: float, z_line: float) -> void:
	## Viaduct: repeated pillars and deck segments become MultiMeshes; the
	## station hall merges into the district mesh at its position.
	var s := -WORLD / 2.0 + 10.0
	while s < WORLD / 2.0 - 10.0:
		_pillar_xfs.append(Transform3D(Basis(), Vector3(x, 6.0, s)))
		_metro_seg_xfs.append(Transform3D(Basis(), Vector3(x, 12.4, s)))
		s += 22.0
	_dist_box(Vector3(3.4, 3.2, 30.0), Vector3(x, 14.6, -40.0), Color(0.85, 0.87, 0.90))
	_dist_box(Vector3(3.5, 0.7, 30.0), Vector3(x, 14.0, -40.0), Color(0.18, 0.44, 0.70))


# ---------------------------------------------------------------- UI

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_hud_name = Label.new()
	_hud_name.position = Vector2(16, 12)
	_hud_name.add_theme_font_size_override("font_size", 22)
	UiStyle.outline(_hud_name, 5)
	layer.add_child(_hud_name)
	_hud_clock = Label.new()
	_hud_clock.position = Vector2(16, 44)
	_hud_clock.add_theme_font_size_override("font_size", 16)
	UiStyle.outline(_hud_clock, 5)
	layer.add_child(_hud_clock)
	_hud_day = Label.new()
	_hud_day.position = Vector2(16, 70)
	_hud_day.add_theme_font_size_override("font_size", 13)
	UiStyle.outline(_hud_day, 5)
	layer.add_child(_hud_day)

	# Armor vest rail (issue #388): blue, above the HP bar, only up
	# while the vest holds charge.
	_hud_armor_bg = ColorRect.new()
	_hud_armor_bg.color = Color(0.0, 0.0, 0.0, 0.55)
	_hud_armor_bg.position = Vector2(16, 84)
	_hud_armor_bg.size = Vector2(220, 8)
	_hud_armor_bg.visible = false
	layer.add_child(_hud_armor_bg)
	_hud_armor_fill = ColorRect.new()
	_hud_armor_fill.color = Color(0.35, 0.55, 0.95)
	_hud_armor_fill.position = Vector2(18, 86)
	_hud_armor_fill.size = Vector2(216, 4)
	_hud_armor_fill.visible = false
	layer.add_child(_hud_armor_fill)
	_hud_hp_bg = ColorRect.new()
	_hud_hp_bg.color = Color(0.0, 0.0, 0.0, 0.55)
	_hud_hp_bg.position = Vector2(16, 96)
	_hud_hp_bg.size = Vector2(220, 14)
	_hud_hp_bg.visible = false
	layer.add_child(_hud_hp_bg)
	_hud_hp_fill = ColorRect.new()
	_hud_hp_fill.color = Color(0.25, 0.85, 0.3)
	_hud_hp_fill.position = Vector2(19, 99)
	_hud_hp_fill.size = Vector2(214, 8)
	_hud_hp_fill.visible = false
	layer.add_child(_hud_hp_fill)
	_hud_hp_text = Label.new()
	_hud_hp_text.position = Vector2(242, 93)
	_hud_hp_text.add_theme_font_size_override("font_size", 13)
	UiStyle.outline(_hud_hp_text, 5)
	_hud_hp_text.visible = false
	layer.add_child(_hud_hp_text)
	# Wanted readout (issue #398, audit U6): real star glyphs, drawn as
	# five-point polygons with a dark rim, right-anchored so the top-
	# right column hugs the edge at a fixed margin instead of absolute
	# pixels (audit U14).
	_hud_stars = HudStars.new()
	_hud_stars.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_hud_stars.offset_left = -240.0
	_hud_stars.offset_top = 12.0
	_hud_stars.offset_right = -16.0
	_hud_stars.offset_bottom = 46.0
	layer.add_child(_hud_stars)
	# The one prompt + toast bus (issue #398, audit U1/U18): every
	# bottom-band system posts here; one prompt owns the -84 slot, the
	# toast owns -46 with entry/exit animation.
	_prompt_bus = PromptBus.new()
	add_child(_prompt_bus)
	# Sprint stamina (issue #154): slim cyan bar under the HP bar,
	# hidden while full — it only surfaces when the legend is burning it.
	_hud_stam_bg = ColorRect.new()
	_hud_stam_bg.color = Color(0.0, 0.0, 0.0, 0.55)
	_hud_stam_bg.position = Vector2(16, 116)
	_hud_stam_bg.size = Vector2(220, 10)
	_hud_stam_bg.visible = false
	layer.add_child(_hud_stam_bg)
	_hud_stam_fill = ColorRect.new()
	_hud_stam_fill.color = Color(0.30, 0.85, 1.0)
	_hud_stam_fill.position = Vector2(19, 118)
	_hud_stam_fill.size = Vector2(214, 6)
	_hud_stam_fill.visible = false
	layer.add_child(_hud_stam_fill)
	_hud_radio = Label.new()
	_hud_radio.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_hud_radio.offset_left = -320.0
	_hud_radio.offset_top = 74.0
	_hud_radio.offset_right = -16.0
	_hud_radio.offset_bottom = 100.0
	_hud_radio.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hud_radio.add_theme_font_size_override("font_size", 15)
	_hud_radio.add_theme_color_override("font_color", Color(1.0, 0.83, 0.25))
	UiStyle.outline(_hud_radio, 5)
	_hud_radio.visible = false
	layer.add_child(_hud_radio)
	_flash = ColorRect.new()
	_flash.color = Color(0.8, 0.05, 0.05, 0.0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_flash)
	_fade = ColorRect.new()
	_fade.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)
	_hud_msg = Label.new()
	_hud_msg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_msg.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hud_msg.add_theme_font_size_override("font_size", 40)
	UiStyle.outline(_hud_msg, 6)
	_hud_msg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_msg.visible = false
	layer.add_child(_hud_msg)
	_minimap = MiniMapScript.new()
	_minimap.setup(WORLD, PITCH, ROAD, GRID + 1, _landmarks)
	_minimap.set_rings(OsmCityScript.minimap_rings(_block_center(5, 5)))
	# Issue #346 phase 3: the Chandni galis and the Kartavya Path
	# axis join the CP rings on the minimap — the rebuilt districts
	# read as streets on the map, not dead space.
	_minimap.set_polylines(
			OsmChandniScript.minimap_polylines(_block_center(2, 7))
			+ OsmRajpathScript.minimap_polylines(
					_block_center(3, 3)))
	layer.add_child(_minimap)
	# Routing chevron and the full-screen city map (issue #189). The map
	# joins the HUD layer above the minimap; it freezes the world while
	# open, like the pause menu.
	_route_arrow = RouteArrowScript.new()
	_route_arrow.setup()
	layer.add_child(_route_arrow)
	# Post overlay (issue #392): vignette + grain sit between the world
	# and the HUD — layer 9, under every control.
	var post := PostOverlayScript.new()
	add_child(post)
	_map_screen = MapScreenScript.new()
	_map_screen.setup(WORLD, PITCH, ROAD, GRID + 1, _landmarks)
	_map_screen.waypoint_chosen.connect(_on_waypoint_chosen)
	_map_screen.waypoint_cleared.connect(_on_waypoint_cleared)
	# Issue #399 (audit U3): the full map owns the corner — the minimap
	# stands down while it is open instead of double-drawing.
	_map_screen.map_opened.connect(func() -> void:
		if _minimap != null:
			_minimap.visible = false)
	_map_screen.map_closed.connect(func() -> void:
		if _minimap != null and _playing:
			_minimap.visible = true)
	layer.add_child(_map_screen)


func _open_credits(from_pause := false) -> void:
	## Credits overlay (issue #211): reachable from the title screen
	## and the pause menu.
	if _credits != null:
		_credits.open(from_pause)


func _open_stats(from_pause := false) -> void:
	## Session stats overlay (issue #211): a pause-menu page.
	if _stats_page != null:
		_stats_page.open(from_pause)


func _build_select_ui() -> void:
	_select_layer = CanvasLayer.new()
	_select_layer.layer = 20
	add_child(_select_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.06, 0.05, 0.16, 0.95)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_select_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_select_layer.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	var title := Label.new()
	title.text = "DELHI FREETOWN LOOT"
	title.add_theme_font_size_override("font_size", 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var sub := Label.new()
	sub.text = "Delhi's open world — free, in your browser, out now."
	sub.add_theme_font_size_override("font_size", 15)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	# Issue #443 (gate 5): the board spoke only English — the street
	# outside doesn't. Bilingual taglines through the bundled Noto
	# fonts (SIL OFL, credits already carry them; the same language-
	# mix vocabulary the streetside boards set in #437).
	var hi := Label.new()
	hi.text = "दिल्ली की गलियाँ — तुम्हारा शहर"
	hi.add_theme_font_override("font", HINDI_FONT)
	hi.add_theme_font_size_override("font_size", UiStyle.PT_BODY)
	hi.modulate = UiStyle.GOLD
	hi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.outline(hi)
	box.add_child(hi)
	var pa := Label.new()
	pa.text = "ਦਿੱਲੀ ਦੀਆਂ ਗਲੀਆਂ — ਤੁਹਾਡਾ ਸ਼ਹਿਰ"
	pa.add_theme_font_override("font", GURMUKHI_FONT)
	pa.add_theme_font_size_override("font_size", UiStyle.PT_SMALL)
	pa.modulate = UiStyle.MINT
	pa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.outline(pa)
	box.add_child(pa)
	var stamp := Label.new()
	stamp.text = "v%s · full-fledged build" % Game.VERSION
	stamp.add_theme_font_size_override("font_size", 12)
	stamp.modulate = Color(1.0, 1.0, 1.0, 0.55)
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(stamp)
	# Issue #399 (audit U10): one column per legend — portrait card with
	# its start button directly under it. The old layout stacked three
	# unlabeled portraits above three full-width buttons that had been
	# stretched to the hint wall's width by the VBox fill, so nothing
	# associated card N with button N and every button read as a
	# 1 140 px loading bar.
	var saved := SaveGame.read()
	_wardrobe.restore(saved.get("wardrobe", {}))
	var first_btn: Button = null

	if not saved.is_empty():
		var cont_def := _character_by_id(String(saved.get("character", "")))
		if not cont_def.is_empty():
			var runs := 0
			for id in saved.get("missions_completed", {}):
				runs += int(saved["missions_completed"][id])
			var cont := Button.new()
			cont.text = "CONTINUE  ·  %s\nRs %d  ·  %d missions run" % [
					String(cont_def["name"]), int(saved.get("cash", 0)), runs]
			cont.custom_minimum_size = Vector2(480, 0)
			cont.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			# Audit U10: the save-protecting action gets the gold accent —
			# it must not read as just another legend row.
			_menu_button_style(cont, Color(1.0, 0.85, 0.2))
			cont.pressed.connect(_start_game.bind(cont_def, saved))
			box.add_child(cont)
			first_btn = cont
			var fresh := Label.new()
			fresh.text = "— or pick a legend below —"
			fresh.add_theme_font_size_override("font_size", 12)
			fresh.modulate = Color(1.0, 1.0, 1.0, 0.6)
			fresh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(fresh)

	var legends := HBoxContainer.new()
	legends.alignment = BoxContainer.ALIGNMENT_CENTER
	legends.add_theme_constant_override("separation", 22)
	box.add_child(legends)
	# One fixed column width: name-length differences must not leak
	# into the card sizes (pass-2 lesson — the longest name widened its
	# whole column, so the #152 distinctness gate saw three different
	# card sizes).
	const COL_W := 220.0
	for def in Game.CHARACTERS:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		col.custom_minimum_size = Vector2(COL_W, 0)
		legends.add_child(col)
		col.add_child(_portrait_card(def))
		# Issue #399 pass 2: Button text cannot wrap, so the role line
		# was stretching every plate to ~345 px. The button carries the
		# name (the actual pick), the role reads as a wrapped caption
		# under it — and both stay at the portrait's width.
		var btn := Button.new()
		btn.text = String(def["name"])
		btn.add_theme_font_size_override("font_size", 14)
		btn.custom_minimum_size = Vector2(COL_W, 0)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_menu_button_style(btn)
		btn.pressed.connect(_start_game.bind(def))
		col.add_child(btn)
		var role := Label.new()
		role.text = String(def["role"])
		role.add_theme_font_size_override("font_size", 12)
		role.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		role.custom_minimum_size = Vector2(COL_W, 0)
		role.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		role.modulate = Color(1.0, 1.0, 1.0, 0.8)
		col.add_child(role)
		if first_btn == null:
			first_btn = btn

	# Audit U10: the controls hint is two wrapped lines inside the
	# content column (the old single-line wall set the whole VBox's
	# width and never wrapped); debug binds (X/C) are gone — they are
	# developer keys, not title-screen copy.
	var hint := Label.new()
	hint.text = "WASD move · Shift run · E vehicle/metro · F mission · H horn · V bat swing · N radio · Q/R street food · T/Y tailor outfits · Tab switch character · M map · F9 save · Esc pause"
	hint.add_theme_font_size_override("font_size", 12)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(560, 0)
	hint.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate = Color(1.0, 1.0, 1.0, 0.75)
	box.add_child(hint)
	var pad_hint := Label.new()
	pad_hint.text = "Gamepad · stick move · A interact · B horn · R3 bat · X radio · Y switch · RB sprint · LB map · D-pad food · D-pad L/R tailor · Select pause · Start save · touch pad UI on touchscreens"
	pad_hint.add_theme_font_size_override("font_size", 12)
	pad_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pad_hint.custom_minimum_size = Vector2(560, 0)
	pad_hint.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pad_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pad_hint.modulate = Color(1.0, 1.0, 1.0, 0.75)
	box.add_child(pad_hint)
	var credits_btn := Button.new()
	credits_btn.text = "CREDITS"
	credits_btn.custom_minimum_size = Vector2(220, 0)
	credits_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_menu_button_style(credits_btn)
	credits_btn.pressed.connect(_open_credits)
	box.add_child(credits_btn)
	# Keyboard/gamepad focus lands on the highest-priority action (audit
	# #399: visible focus + no mouse requirement to start).
	if first_btn != null:
		first_btn.call_deferred("grab_focus")


func _menu_button_style(btn: Button, accent := Color(0.35, 0.45, 0.75)) -> void:
	## Issue #399: one button treatment for every menu surface — flat
	## dark fill, hover lift, and a REAL focused state (fill change +
	## accent border, not the default hairline outline).
	var base := StyleBoxFlat.new()
	base.bg_color = Color(0.10, 0.10, 0.16, 0.92)
	base.set_corner_radius_all(4)
	base.content_margin_left = 10.0
	base.content_margin_right = 10.0
	base.content_margin_top = 6.0
	base.content_margin_bottom = 6.0
	var hover := base.duplicate()
	hover.bg_color = Color(0.16, 0.16, 0.24, 0.95)
	var focus := base.duplicate()
	focus.bg_color = Color(0.14, 0.14, 0.22, 0.97)
	focus.border_color = accent
	focus.set_border_width_all(2)
	var press := base.duplicate()
	press.bg_color = Color(0.07, 0.07, 0.12, 0.97)
	btn.add_theme_stylebox_override("normal", base)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", focus)
	btn.add_theme_stylebox_override("pressed", press)


func _portrait_card(def: Dictionary) -> Control:
	## Title-screen close-up of one legend: the rigged model idles and
	## slowly turns in its own viewport — the Sardar's turban and
	## each legend's outfit colors show at a glance before picking.
	var svc := SubViewportContainer.new()
	svc.stretch = true
	# Issue #399: 220x230 — column-width and tall enough to keep the
	# legends' feet on the card (the 128x168 crop amputated them, and
	# the camera rig already frames for a taller view).
	svc.custom_minimum_size = Vector2(220, 230)
	var vp := SubViewport.new()
	vp.size = Vector2i(220, 230)
	# Issue 152: each portrait needs its OWN 3D world. A SubViewport
	# otherwise shares the root world, so all three legend models stack
	# into one scenario and the identical portrait cameras render the
	# same overlapping figures on every card (three pink panels plus a
	# floating helmet blob in the owner's screenshot).
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.10, 0.09, 0.22)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.55, 0.62)
	env.ambient_light_energy = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-38.0, 55.0, 0.0)
	lamp.light_energy = 1.2
	vp.add_child(lamp)
	# Issue 291 Phase 2: legends ride the CC0 Casual candidate pair.
	var path: String = CharactersScript.legend_model(String(def.get("id")))
	# Issue 161: portraits spawn at each legend's own height so the
	# trio's distinct builds read on the cards immediately.
	var model := _chars.spawn(path, float(def.get("height", 1.72)))
	_chars.dress_legend(model, _wardrobe.dress_def(def))
	# Slice #451: distinct per-legend yaw. The select screen spins every
	# holder at the same rate from the same frame, so the trio shares one
	# facing and the two male cards read as one figure squared to the
	# camera (the #152 gate's worst pair was sardarji/monty at 6.64 —
	# the closest to identical). One-time holder-local offsets (the
	# tailoring gear rides the holder, so it turns with the body) hold
	# the silhouettes apart at every glance: monty angled to the
	# viewer's left, sardarji to the right, riya near-frontal.
	match String(def.get("id", "")):
		"monty":
			model.rotate_y(-0.49)
		"sardarji":
			model.rotate_y(0.49)
		"riya":
			model.rotate_y(0.10)
	vp.add_child(model)
	# Title cards deliberately do NOT play the retargeted idle clip
	# (issue #291): AnimationPlayer-driven playback of the retargeted
	# clips blanks the skinned candidate bodies inside own-world
	# SubViewports under llvmpipe/OpenGL — every card renders empty
	# navy panels and the #152 distinctness gate fails at 0.00. Probes:
	# skipping playback renders all three bodies (gate 7.37); deferring
	# playback 5 frames still blanks them; the clip keys themselves are
	# all finite + normalized, and LivelyRig's direct bone-pose writes
	# (spawn) keep animating — so the cards stay subtly alive while the
	# bodies pose in bind rest. Street playback is unaffected (worker
	# pair ships since #315).
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.transform = Transform3D(
			Basis.looking_at(Vector3(0.0, -0.25, -2.3).normalized(), Vector3.UP),
			Vector3(0.0, 1.5, 2.3))
	vp.add_child(cam)
	_portrait_models.append(model)
	_portrait_views.append(vp)
	return svc


func apply_quality_now(mode: String) -> void:
	## Pause SETTINGS entry point (issue 270): sanitize, live-apply every
	## knob without a reload, and arm or disarm the AUTO watcher. The
	## pause menu persists the mode; this only applies it.
	_quality_mode = QualityScript.sanitize(mode)
	_quality_low = QualityScript.effective_low(_quality_mode)
	# tier_scale rides along (issue 270): anything spawned AFTER a live
	# switch must tier at the new preset, or late traffic/dressing would
	# poke through the LOW cull distance a minute into the session.
	LodScript.tier_scale = QualityScript.LOW_LOD_SCALE if _quality_low else 1.0
	LodScript.rescale(self, QualityScript.LOW_LOD_SCALE if _quality_low else 1.0)
	PedestrianScript.crowd_scale = QualityScript.LOW_CROWD_SCALE if _quality_low else 1.0
	TrafficScript.density_scale = QualityScript.LOW_CROWD_SCALE if _quality_low else 1.0
	QualityScript.apply_sun(sun, _quality_low)
	if _quality_mode == "auto":
		if _quality_watch == null and _playing:
			_quality_watch = QualityScript.Watch.new(self)
			add_child(_quality_watch)
	elif _quality_watch != null:
		_quality_watch.queue_free()
		_quality_watch = null


func _auto_quality_drop() -> void:
	## Watcher callback (issue 270): sustained frame overrun on AUTO drops
	## the session to LOW. The drop is session-only — the stored setting
	## stays AUTO, so a stronger machine tomorrow still boots HIGH.
	_quality_low = true
	LodScript.tier_scale = QualityScript.LOW_LOD_SCALE
	LodScript.rescale(self, QualityScript.LOW_LOD_SCALE)
	PedestrianScript.crowd_scale = QualityScript.LOW_CROWD_SCALE
	TrafficScript.density_scale = QualityScript.LOW_CROWD_SCALE
	QualityScript.apply_sun(sun, true)
	if _quality_watch != null:
		_quality_watch.queue_free()
		_quality_watch = null


func _start_game(def: Dictionary, save: Dictionary = {}) -> void:
	Game.selected_character = def
	_select_layer.visible = false
	_score.stop_title()
	for v in _portrait_views:
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_hud_name.text = String(def["name"])

	player = PlayerScript.new()
	player.setup(_wardrobe.dress_def(def))
	player.position = Vector3(ROAD / 2.0 + 2.0, 1.0, 2.0 * PITCH - BLOCK)
	# Spawn safety: slide along the road until solid ground sits right below,
	# so a fresh game never opens inside or atop stray geometry.
	var space := get_world_3d().direct_space_state
	if space != null:
		for i in 12:
			var probe := player.position + Vector3(i * 1.5, 0.0, 0.0)
			var pq := PhysicsRayQueryParameters3D.create(
					probe + Vector3(0, 3.0, 0), probe + Vector3(0, -1.0, 0))
			var phit := space.intersect_ray(pq)
			if phit and absf(float(phit.position.y) - probe.y) < 2.2:
				player.position = probe
				break
	add_child(player)
	_traffic.register_player(player)
	if _gali_ricks != null:
		_gali_ricks.register_player(player)
	_monsoon.register_player(player)
	_peds.register_player(player)
	_wildlife.register_player(player)
	_police = PoliceScript.new()
	add_child(_police)
	_police.setup(WORLD, PITCH, ROAD, GRID + 1)
	_police.register_player(player)
	_police.stars_changed.connect(_on_stars_changed)
	_police.escaping_changed.connect(_on_stars_escaping)
	_police.arrested.connect(_on_arrested)
	_police.spiked.connect(_on_spiked)
	_police.roadblock_crash.connect(_on_roadblock_crash)
	player.landed_hard.connect(_on_landed_hard)
	player.stamina_changed.connect(_on_stamina_changed)
	# Combat core (issue #388): tools, rounds, vests and the street
	# crates that refill them.
	_weapons = WeaponsScript.new()
	add_child(_weapons)
	_weapons.link(player, _peds, _police, _audio,
			Callable(self, "_show_toast"), Callable(self, "_combat_shake"))
	_weapons.weapon_changed.connect(func(_i: int) -> void:
		if _hud_weapon != null:
			_hud_weapon.queue_redraw())
	_pickups = PickupsScript.new()
	add_child(_pickups)
	_pickups.setup(player, _landmarks, _pickup_spots(),
			Callable(self, "_show_toast"))
	_pickups.granted.connect(_on_pickup_granted)
	# Economy sinks (issue #394): the flat and the back-alley arms
	# counter — money goes IN somewhere now.
	_safehouse = SafehouseScript.new()
	add_child(_safehouse)
	_safehouse.setup(Vector3(-9.0, 0.0, 44.0), _prompt_bus,
			Callable(_missions, "spend"), Callable(self, "_sleep_at_home"),
			Callable(self, "_show_toast"))
	_safehouse.restore_owned(bool(save.get("safehouse", false)))
	_safehouse.bought.connect(func() -> void:
		if _minimap != null:
			_minimap.set_property(_safehouse.marker_pos()))
	if _safehouse.owned() and _minimap != null:
		_minimap.set_property(_safehouse.marker_pos())
	_arms_shop = ArmsShopScript.new()
	add_child(_arms_shop)
	_arms_shop.setup(Vector3(-14.0, 0.0, 68.0), _prompt_bus,
			Callable(_missions, "spend"),
			Callable(self, "_arms_grant"), Callable(self, "_show_toast"))
	_hud_weapon = HudWeaponScript.new()
	_hud_weapon.setup(_weapons)
	_hud_name.get_parent().add_child(_hud_weapon)
	_health = HealthScript.new()
	add_child(_health)
	_health.changed.connect(_on_health_changed)
	_health.damaged.connect(_on_health_damaged)
	_health.died.connect(_on_died)
	_health.armor_changed.connect(_on_armor_changed)
	_hud_hp_bg.visible = true
	_hud_hp_fill.visible = true
	_hud_hp_text.visible = true
	_on_health_changed(_health.hp, _health.MAX_HP)
	_missions = MissionScript.new()
	add_child(_missions)
	_missions.register_player(player)
	_missions.mission_completed.connect(_on_mission_completed)
	# Shove-dare feed (issue #393): crowd knockdowns land in the active
	# count objective.
	_peds.knocked.connect(_missions.note_knock)
	_missions.mission_failed.connect(_on_mission_failed)
	_missions.payoff_unlocked.connect(_on_payoff_unlocked)
	_food.register(player, _health, _missions, _audio, _prompt_bus)
	_railway.register(player, _audio)
	_wardrobe.register(player, _missions, _audio, Callable(self, "_autosave_silent"), _prompt_bus)
	_interiors.register(player, _audio)
	_interiors3.register(player, _audio)
	_interiors2.register(player, _audio, _prompt_bus)
	_taxi.register(player, _missions, _prompt_bus)
	_courier.register(player, _missions, _prompt_bus)
	_photo = PhotoScript.new()
	add_child(_photo)
	_photo.setup(camera, player, world_env)
	# Issue #100 part 2: the touch-layer PHOTO button toggles photo mode
	# through this callable (event-based input never sees synthetic
	# action presses).
	_touch.bind_photo(Callable(_photo, "toggle"))
	# First-boot spawn framing (issue #95): park the camera high on the
	# mall road behind spawn so the opening shot holds the player, the
	# gold START HERE beacon and the road toward India Gate — then the
	# normal follow lerp eases in. Returning saves spawn tight.
	_cam_anchor = player.position
	if save.is_empty():
		_cam_anchor = player.position + Vector3(0.0, 10.0, 17.0)
	_audio.set_player(player)
	_audio.start_ambient()
	_minimap.visible = true

	var spots := [
		[Vector3(ROAD / 2.0 + 1.5, 1.0, 2.0 * PITCH - BLOCK - 12.0), 0.0, "auto"],
		[Vector3(ROAD / 2.0 + 1.2, 1.0, 2.0 * PITCH - BLOCK + 6.0), 0.0, "scooter"],
		[Vector3(-ROAD / 2.0 - 1.2, 1.0, 2.0 * PITCH - BLOCK - 10.0), PI, "scooter"],
		[Vector3(-ROAD / 2.0 - 1.5, 1.0, -PITCH + 6.0), PI, "car"],
		[Vector3(3.0 * PITCH - BLOCK, 1.0, ROAD / 2.0 + 1.5), PI / 2.0, "car"],
		[Vector3(-2.0 * PITCH + 8.0, 1.0, ROAD / 2.0 + 1.5), PI / 2.0, "van"],
		[Vector3(4.0 * PITCH - BLOCK + 20.0, 1.0, -ROAD / 2.0 - 1.5), -PI / 2.0, "auto"],
		[Vector3(ROAD / 2.0 + 1.5, 1.0, -3.0 * PITCH + 8.0), 0.0, "car"],
		[Vector3(-3.0 * PITCH + 4.0, 1.0, -ROAD / 2.0 - 1.5), -PI / 2.0, "van"],
	]
	for spot in spots:
		var a := AutoScript.new()
		a.setup(spot[0], spot[1], spot[2])
		add_child(a)
		a.set_speed_bumps(_speed_bumps)
		a.bump_hit.connect(_on_bump_hit)
		_autos.append(a)

	# Kaali-Peeli garage pad (issue #347, slice 2): the showroom kerb by
	# the spawn row. Foot traffic only — browse with [ ], buy/ride with G;
	# purchases checkpoint through the shared silent autosave.
	_garage_pad = GaragePad.new()
	add_child(_garage_pad)
	_garage_pad.setup(player, _missions, _garage,
			Callable(self, "_garage_rollout"), Callable(self, "_riding_vehicle"),
			Callable(self, "_autosave_silent"), _prompt_bus)
	# Issue #399 (audit U15): +12 m up the kerb — the pad used to sit
	# ~4 m from the spawn point, so every fresh boot opened with the
	# garage browse prompt on screen.
	_garage_pad.place(Vector3(ROAD / 2.0 + 5.5, 0.0,
			2.0 * PITCH - BLOCK + 14.0))

	_playing = true
	# AUTO preset arms the FPS watcher once play starts (issue 270); a
	# pinned HIGH/LOW session never spawns it.
	if _quality_mode == "auto" and _quality_watch == null:
		_quality_watch = QualityScript.Watch.new(self)
		add_child(_quality_watch)
	_touch.set_active(true)
	# Issue #271: the goal checklist card. Pre-#271 saves carry no
	# "onboarding" key, so setup() stays dark for them — fresh saves
	# (and resumed fresh saves) are its one and only audience.
	_onboarding = OnboardingScript.new()
	add_child(_onboarding)
	_onboarding.setup(save, _missions.intro_giver_pos(), _audio,
			save.is_empty())
	_onboarding.all_clear.connect(func(): _show_toast("CHECKLIST CLEAR — THE STREETS ARE YOURS"))
	if not save.is_empty():
		_apply_save(save)
	else:
		# Fresh game (issue #210): the debut wallet — petty cash for a
		# chai or two while the fare meter warms up.
		_missions.set_cash(START_CASH)
		_show_controls_card()


# ---------------------------------------------------------------- first boot

func _show_controls_card() -> void:
	## Issue #95: first boot only — a dismissable card with the controls
	## and where the first job waits, so a fresh player is never lost.
	_controls_card = CanvasLayer.new()
	_controls_card.layer = 15
	add_child(_controls_card)
	var scrim := ColorRect.new()
	scrim.color = Color(0.0, 0.0, 0.0, 0.35)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_controls_card.add_child(scrim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_controls_card.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel())
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var title := Label.new()
	title.text = "FIRST DAY ON THE STREET"
	title.add_theme_font_size_override("font_size", 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var body := Label.new()
	body.text = "The whole game, free — no install, no launcher, straight from a browser tab.\nWASD move · Shift sprint · E enter or exit vehicles · metro lifts reach the platform\nH horn · V bat swing (shoves the crowd, defensive only) · N radio · Q chai · R samosa · T buy outfits · B bribe the police\nTab switch legend · M map · P photo mode · F9 save · Esc pause\nYour first job waits at the gold START HERE beacon up the road"
	body.add_theme_font_size_override("font_size", 14)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(body)
	var ok := Button.new()
	ok.text = "GOT IT — HIT THE STREET"
	ok.pressed.connect(_dismiss_controls_card)
	box.add_child(ok)
	_card_alive = 0.6


func _dismiss_controls_card() -> void:
	if _controls_card != null and is_instance_valid(_controls_card):
		_controls_card.queue_free()
	_controls_card = null
	# Issue #399 (audit U2): the checklist card now takes the baton —
	# fresh boots read one card at a time instead of two overlapping.
	if _onboarding != null and is_instance_valid(_onboarding) \
			and _onboarding.has_method("reveal"):
		_onboarding.reveal()


func _unhandled_input(event: InputEvent) -> void:
	## Any key, pad button or click clears the first-boot card (once the
	## instant-open guard has passed); the event is consumed so the same
	## press does not also trigger gameplay.
	if _controls_card == null or not is_instance_valid(_controls_card):
		return
	if _card_alive > 0.0:
		return
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton:
		_dismiss_controls_card()
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
	_card_alive = maxf(_card_alive - delta, 0.0)
	_update_day(delta)
	_weather.tick(delta, day_t, camera)
	var grip := 1.0 - _weather.wetness * 0.55
	if player != null and is_instance_valid(player):
		player.grip = grip
	if current_auto != null:
		current_auto.grip = 1.0 - _weather.wetness * 0.5
	_apply_wetness()
	_audio.set_rain(_weather.intensity)
	_audio.set_wetness(_weather.wetness)
	_monsoon.tick(delta, _weather.intensity, _weather.wetness,
			camera, current_auto)
	_raingear.tick(delta, _weather.intensity, _weather.wetness, camera)
	if _food != null:
		_food.set_rain_demand(_weather.intensity)
	if not _playing:
		for m in _portrait_models:
			m.rotate_y(delta * 0.7)
		return
	_impact_cd = maxf(_impact_cd - delta, 0.0)
	_chaos_cd = maxf(_chaos_cd - delta, 0.0)
	_jam_side_cd = maxf(_jam_side_cd - delta, 0.0)
	# Silent checkpoint save on a slow clock (issue 169): a browser
	# refresh can never cost more than ~90 seconds of progress.
	_autosave_t += delta
	if _autosave_t >= AUTOSAVE_INTERVAL:
		_autosave_t = 0.0
		_autosave_silent()
	# Issue #271: the checklist's beacon goal tracks the player on foot.
	if _onboarding != null and is_instance_valid(_onboarding) \
				and player != null and is_instance_valid(player):
		_onboarding.tick_beacon(player.global_position)
	var cc := _block_center(2, 7)
	var ccd := Vector2(player.global_position.x - cc.x, player.global_position.z - cc.z).length()
	if not _chandni_seen and ccd < 34.0:
		_chandni_seen = true
		_show_toast("CHANDNI CHOWK · moonlight bazaar")
	elif _chandni_seen and ccd > 60.0:
		_chandni_seen = false
	if _switch_lock > 0.0:
		_switch_lock = maxf(_switch_lock - delta, 0.0)
		if _switch_lock <= 0.0 and _switch_pending_release:
			_switch_pending_release = false
			if not _dead:
				player.controls_enabled = true
	if not _dead:
		if Input.is_action_just_pressed("interact"):
			_toggle_vehicle()
		if Input.is_action_just_pressed("switch_character"):
			_switch_character()
		if Input.is_action_just_pressed("horn"):
			_audio.horn(current_auto.kind if current_auto != null else "auto")
		if current_auto == null and not _metro_riding and Input.is_action_just_pressed("swing"):
			# Issue #350: defensive bat swing — shove through, never hurt.
			if player.swing_bat():
				_peds.bat_shove(player.global_position)
				if _police.bat_ping(player.global_position):
					_show_toast("Police clocked the bat — heat up")
				else:
					_show_toast("Bat swing — crowd shoved back, nobody hurt")
		if current_auto != null and Input.is_action_just_pressed("radio"):
			_hud_radio.text = _radio.cycle_station()
			_show_toast(_hud_radio.text)
			_flash_hud_radio()
		# X/C debug binds retired (issue #388): fire and lock-cycle own
		# those letters now.
		if Input.is_action_just_pressed("save"):
			_save_game()
		if Input.is_action_just_pressed("map") and not _map_screen.visible \
					and get_tree().get_first_node_in_group("photo_mode") == null:
			var map_focus: Node3D = _metro if _metro_riding \
					else (current_auto if current_auto != null else player)
			_map_screen.open(map_focus.global_position, map_focus.rotation.y,
					_missions.active_target(), _waypoint)
			# A pause on the map is as good a checkpoint as any other.
			_autosave_silent()
		if current_auto == null and not _metro_riding and _impact_cd <= 0.0:
			var hazard: float = _traffic.worst_hazard_speed(player.global_position)
			if hazard > 2.5:
				_health.damage(clampf(4.0 + hazard * 1.4, 8.0, 35.0))
				_impact_cd = 0.8
	if current_auto != null:
		_stat_m += current_auto.current_speed() * delta
		current_auto.drive(delta)
		_audio.engine_drive(current_auto.engine_telemetry(), delta)
		player.global_position = current_auto.global_position
		if _chaos_cd <= 0.0 and current_auto.current_speed() > 3.0:
			var struck: int = _peds.vehicle_strike(current_auto.global_position, 2.4)
			if struck > 0:
				_police.chaos_peds(struck)
				_chaos_cd = 0.5
			elif _traffic.ram_speed_at(current_auto.global_position) > 3.0:
				_police.chaos_ram()
				_chaos_cd = 0.5
		# Issue #348: wrong-side gap-running through a live jam —
		# heat per pass, an e-challan for the first one per jam.
		if current_auto.get_instance_id() != _drive_auto_id:
			_drive_auto_id = current_auto.get_instance_id()
			_drive_prev = Vector3.INF
		if _drive_prev == Vector3.INF:
			_drive_prev = player.global_position
		elif _jam_side_cd <= 0.0:
			var drive_vel: Vector3 = (player.global_position - _drive_prev) \
					/ maxf(delta, 0.016)
			if _traffic.player_wrong_side(player.global_position, drive_vel):
				_police.wrong_side_ping()
				_jam_side_cd = 1.5
				if _traffic.jam_fine_unpaid():
					if _missions.spend(JAM_FINE_RS):
						_traffic.jam_fine_paid()
						_show_toast("WRONG SIDE · Rs %d e-challan" % JAM_FINE_RS)
					else:
						_show_toast("WRONG SIDE · challan unpaid — heat rising")
			_drive_prev = player.global_position
		_drive_prev = player.global_position
	elif _metro_riding:
		player.global_position = _metro.carriage_floor_pos()
	_update_camera(delta)
	var focus: Node3D = current_auto if current_auto != null else player
	if _metro_riding:
		focus = _metro
	if _minimap.visible:
		_minimap.track(focus.global_position, focus.rotation.y)
		_minimap.set_mission_target(_missions.active_target())
		_minimap.set_police(_police.jeep_positions())
		_minimap.set_roadblocks(_police.roadblock_positions())
	# Routing chevron (issue #189): the active mission objective leads;
	# a custom map waypoint takes over when no mission runs.
	var route_tgt: Vector3 = _missions.active_target()
	var route_mission := route_tgt.is_finite()
	if not route_mission:
		route_tgt = _waypoint
	_route_arrow.aim(focus.global_position, focus.rotation.y, route_tgt,
			route_mission)
	if _waypoint.is_finite() \
			and focus.global_position.distance_to(_waypoint) < 8.0:
		_waypoint = Vector3.INF
		_minimap.set_waypoint(Vector3.INF)
		_show_toast("WAYPOINT REACHED")
	# Wanted cooling (issue #154): the stars blink while every jeep has
	# lost sight of the player — hold the gap and the heat drains away.
	_blink_t = fmod(_blink_t + delta, 10.0)
	if _stars_escaping and _hud_stars.visible:
		_hud_stars.modulate.a = 0.35 if int(_blink_t * 4.0) % 2 == 0 else 1.0
	elif _hud_stars.modulate.a != 1.0:
		_hud_stars.modulate.a = 1.0
	_taxi.tick(delta, current_auto, player)
	_courier.tick(delta, player)
	_tick_paan_bribe(delta)
	if _safehouse != null:
		_safehouse.tick(player.global_position, not _dead)
	if _arms_shop != null:
		_arms_shop.tick(player.global_position)


func _on_bump_hit(strength: float) -> void:
	## The driven vehicle took a speed bump (issue #69): chassis thunk.
	_audio.thunk(strength)


func _enter_auto(ride: CharacterBody3D) -> void:
	## Issue #389: one enter path for parked and jacked rides — includes
	## the damage-loop hookup (smoke/fire/screech/explosion wiring).
	current_auto = ride
	current_auto.driver_inside = true
	player.visible = false
	_audio.door_chime()
	_audio.engine_start(current_auto.kind)
	if current_auto.has_signal("exploded") \
			and not current_auto.exploded.is_connected(_on_auto_exploded):
		current_auto.exploded.connect(_on_auto_exploded)
	if current_auto.has_signal("screeched") \
			and not current_auto.screeched.is_connected(_on_auto_screeched):
		current_auto.screeched.connect(_on_auto_screeched)
	_radio_on()


func _on_auto_exploded() -> void:
	## The driven machine hit zero (issue #389): blast — the crowd is
	## knocked flat (they get up and flee, nobody is hurt), the legend
	## is thrown clear and priced, the ride is a charred lump.
	if current_auto == null:
		return
	var pos: Vector3 = current_auto.global_position
	var ride: CharacterBody3D = current_auto
	current_auto = null
	player.global_position = pos + Vector3(2.6, 0.5, 2.6)
	player.visible = true
	player.velocity = Vector3.ZERO
	_audio.engine_stop()
	_audio.thunder()
	_audio.gunshot("smg")
	_health.damage(28.0)
	if _peds != null:
		_peds.knockdown_at(pos, 8.0)
	_show_toast("THE RIDE WENT UP · thrown clear — find another")


func _on_auto_screeched(strength: float) -> void:
	## Cornering squeal (issue #389): routed through the brake-squeal
	## voice with the corner's own level.
	if _audio != null and _audio.has_method("corner_squeal"):
		_audio.corner_squeal(strength)


func _toggle_vehicle() -> void:
	if _metro_riding:
		if _metro.dwelling_idx() < 0:
			_show_toast("HOLD ON · STEP OUT AT A STATION")
		else:
			_metro_alight()
		return
	if current_auto != null:
		var exit_pos: Vector3 = current_auto.global_position + current_auto.global_transform.basis.x * 3.2
		player.global_position = exit_pos
		player.visible = true
		current_auto.driver_inside = false
		current_auto = null
		_radio_off()
		_audio.engine_stop()
		_audio.door_chime()
		return
	var best: CharacterBody3D = null
	var best_d := 6.0
	for a in _autos:
		var d: float = a.global_position.distance_to(player.global_position)
		if d < best_d:
			best_d = d
			best = a
	if best != null:
		_enter_auto(best)
		return
	# Carjack (issue #389): no parked ride in reach — the running traffic
	# is. The nearest vehicle converts from the instanced fleet into a
	# real body, the driver bails (knocked flat, they get up and flee),
	# and the heat ticks a full star.
	if _traffic != null and _traffic.has_method("carjack_nearest"):
		var jack: Dictionary = _traffic.carjack_nearest(
				player.global_position, 6.5)
		if not jack.is_empty():
			_traffic.take_vehicle(int(jack["id"]))
			var ride := AutoScript.new()
			ride.setup(Vector3(float(jack["pos"].x), 1.0,
					float(jack["pos"].z)), float(jack["heading"]),
					String(jack["kind"]))
			add_child(ride)
			ride.set_speed_bumps(_speed_bumps)
			ride.bump_hit.connect(_on_bump_hit)
			_autos.append(ride)
			if _peds != null:
				_peds.knockdown_at(ride.global_position, 2.2)
			if _police != null and _police.has_method("_raise"):
				_police._raise(1.0)
			_show_toast("CARJACKED · %s — driver bailed · heat up"
					% String(jack["kind"]).to_upper())
			_enter_auto(ride)
			return
	# Metro platform (issue #218): board at the lit door strip, ride the
	# lift between street and platform, then fall back to jacking traffic.
	if _metro != null:
		var door: Dictionary = _metro.platform_door_near(player.global_position)
		if not door.is_empty():
			_metro_board(int(door["idx"]))
			return
		var lift: Dictionary = _metro.platform_lift_near(player.global_position)
		if not lift.is_empty():
			_metro_descend(int(lift["idx"]))
			return
		var entry: Dictionary = _metro.street_entry_near(player.global_position, 4.2)
		if not entry.is_empty():
			_metro_ascend(int(entry["idx"]))
			return
	# No parked vehicle nearby: take over the closest ambient traffic vehicle.
	# Traffic brakes for the player standing in its lane, so the nearest one
	# is usually stopped when you step in front of it.
	var hit: Dictionary = _traffic.nearest_enterable(player.global_position, 7.0)
	if not hit.is_empty():
		var v := AutoScript.new()
		v.setup(hit["pos"], hit["heading"], hit["kind"])
		add_child(v)
		v.set_speed_bumps(_speed_bumps)
		v.bump_hit.connect(_on_bump_hit)
		_autos.append(v)
		_traffic.take_vehicle(int(hit["id"]))
		current_auto = v
		current_auto.driver_inside = true
		player.visible = false
		_audio.door_chime()
		_audio.engine_start(current_auto.kind)
		_radio_on()


func _riding_vehicle() -> bool:
	## Garage-pad probe (issue #347): true while the player sits behind
	## a windscreen or queues at a metro gate — the pad sells to foot
	## traffic only.
	return current_auto != null or _metro_riding or _metro_wait >= 0


func _garage_rollout(rung: Dictionary) -> void:
	## Garage pad rollout (issue #347): park whatever is current, roll
	## the bought rung out kerbside through the same builder path the
	## street fleet uses — pinned paint, ladder tune — and hand over
	## the keys.
	if current_auto != null:
		current_auto.driver_inside = false
		current_auto = null
		_radio_off()
		_audio.engine_stop()
	var ride := AutoScript.new()
	ride.set_paint(int(rung.get("paint", -1)))
	ride.setup(_garage_pad.rollout_pos(), _garage_pad.rollout_heading(),
			Garage.auto_kind(String(rung.get("body", ""))))
	ride.tune(float(rung.get("top", 1.0)), float(rung.get("pickup", 1.0)))
	add_child(ride)
	ride.set_speed_bumps(_speed_bumps)
	ride.bump_hit.connect(_on_bump_hit)
	_autos.append(ride)
	current_auto = ride
	ride.driver_inside = true
	player.visible = false
	_audio.door_chime()
	_audio.engine_start(ride.kind)
	_radio_on()


func _metro_board(idx: int) -> void:
	## Issue #98 part 2: E at a station gate. If the shuttle is dwelling
	## here, hop straight on; otherwise queue and board its arrival.
	if _metro_riding:
		return
	if not _metro.is_dwelling_at(idx):
		_metro_wait = idx
		_show_toast("METRO · TRAIN EN ROUTE · WAIT AT THE LIT STRIP")
		return
	_metro_wait = -1
	_metro_riding = true
	_metro_board_idx = idx
	player.visible = false
	player.controls_enabled = false
	player.suspend_for_ride()
	_audio.door_chime()
	_cam_anchor = camera.global_position
	_cam_look_pt = _metro.cam_look()
	_show_toast("BOARDED · NEXT STOP " + _metro.station_name(_metro.other_idx(idx)))
	# Issue #271: boarding the shuttle ticks the metro goal.
	if _onboarding != null:
		_onboarding.note_metro()


func _metro_alight() -> void:
	var idx := _metro.dwelling_idx()
	_metro_riding = false
	_metro_board_idx = -1
	player.visible = true
	player.controls_enabled = true
	player.global_position = _metro.platform_alight_pos(idx)
	player.resume_after_ride()
	_audio.door_chime()
	_show_toast("STEP OUT · " + _metro.station_name(idx) + " PLATFORM · LIFT TO STREET")


func _metro_ascend(idx: int) -> void:
	## Issue #218: the street lift carries you up to the platform.
	player.global_position = _metro.platform_entry_pos(idx)
	_audio.door_chime()
	_show_toast("PLATFORM · " + _metro.station_name(idx) + " · LIT STRIP BOARDS")


func _metro_descend(idx: int) -> void:
	## Issue #218: and back down to the street from the platform lift.
	player.global_position = _metro.lift_street_pos(idx)
	_audio.door_chime()
	_show_toast("STREET · " + _metro.station_name(idx))


func _metro_clear_ride() -> void:
	## Death/busted path: nobody rides the shuttle through a respawn.
	_metro_riding = false
	_metro_wait = -1
	_metro_board_idx = -1
	player.visible = true
	player.resume_after_ride()


func _on_metro_arrived(idx: int, stop_name: String) -> void:
	if _metro_wait == idx:
		if _metro.on_platform(player.global_position):
			_metro_board(idx)
		else:
			_metro_wait = -1
			_show_toast("TRAIN AT " + stop_name + " · BOARD FROM THE PLATFORM")
	elif _metro_riding:
		_show_toast("ARRIVED · " + stop_name + " · E TO STEP OUT")


func _on_metro_departed(_idx: int, next_name: String) -> void:
	if _metro_riding:
		_show_toast("DEPARTING · NEXT STOP " + next_name)


func _capture_board_metro() -> void:
	## Screenshot hook (issue #98): straight onto the shuttle from boot.
	_metro_riding = true
	_metro_board_idx = maxi(_metro.dwelling_idx(), 0)
	player.visible = false
	player.controls_enabled = false
	player.suspend_for_ride()
	_cam_anchor = camera.global_position
	_cam_look_pt = _metro.cam_look()


func _radio_on() -> void:
	## Ignition: head unit resumes the last station, HUD strip lights up.
	_radio.set_active(true)
	_hud_radio.text = _radio.label()
	_hud_radio.visible = true
	_hud_radio.modulate.a = 1.0


func _radio_off() -> void:
	_radio.set_active(false)
	_chase_radio_paused = false
	_hud_radio.visible = false


func _flash_hud_radio() -> void:
	## Station-switch flash: the strip pulses in with the new preset name.
	if _hud_radio_tween != null and _hud_radio_tween.is_valid():
		_hud_radio_tween.kill()
	_hud_radio.modulate.a = 0.25
	_hud_radio_tween = create_tween()
	_hud_radio_tween.tween_property(_hud_radio, "modulate:a", 1.0, 0.45)


# ---------------------------------------------------------------- switch

func _switch_character() -> void:
	if not _playing or _dead or _switch_lock > 0.0 \
			or player == null or not is_instance_valid(player):
		return
	if not player.controls_enabled:
		return
	if current_auto != null or _metro_riding:
		_show_toast("STEP OUT OF THE RIDE TO SWITCH")
		return
	var cur_id := String(Game.selected_character.get("id", ""))
	_stash_character(cur_id)
	var nxt: Dictionary = Game.CHARACTERS[(_char_index(cur_id) + 1) % Game.CHARACTERS.size()]
	Game.selected_character = nxt
	_hud_name.text = String(nxt["name"])
	player.swap_character(_wardrobe.dress_def(nxt))
	var st: Dictionary = _char_states.get(String(nxt["id"]), {})
	if st.is_empty():
		# First outing: debut beside the previous character's spot.
		player.global_position += Vector3(1.4, 0.0, 0.9)
		player.global_position.y = maxf(player.global_position.y, 1.0)
		player.velocity = Vector3.ZERO
		_health.restore(100.0)
		_missions.set_cash(START_CASH)
	else:
		player.global_position = st["pos"]
		player.rotation.y = float(st["heading"])
		player.velocity = Vector3.ZERO
		_health.restore(float(st["hp"]))
		_missions.set_cash(int(st["cash"]))
	# Brief control lock while the camera glides over to the new lead.
	_switch_lock = 0.6
	_switch_pending_release = true
	player.controls_enabled = false
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash.color.a = 0.16
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash, "color:a", 0.0, 0.45)
	_show_toast("NOW PLAYING · " + String(nxt["name"]).to_upper())


func _stash_character(id: String) -> void:
	if player == null or not is_instance_valid(player) \
			or _health == null or _missions == null:
		return
	_char_states[id] = {
		"pos": player.global_position,
		"heading": player.rotation.y,
		"hp": _health.hp,
		"cash": _missions.cash,
	}


func _char_index(id: String) -> int:
	for i in Game.CHARACTERS.size():
		if String(Game.CHARACTERS[i]["id"]) == id:
			return i
	return 0


func _update_camera(delta: float) -> void:
	if _metro_riding:
		# Interior cam (issue #98 part 2): aisle eye in the middle car,
		# eased in from the street view — benches and poles in frame, the
		# city sliding past the glass.
		_cam_anchor = _cam_anchor.lerp(_metro.cam_eye(), minf(delta * 3.0, 1.0))
		_cam_look_pt = _cam_look_pt.lerp(_metro.cam_look(), minf(delta * 3.0, 1.0))
		camera.position = _cam_anchor
		camera.look_at(_cam_look_pt)
		return
	var target := player
	# On-foot framing follows the 1.78 m player model (issue 128);
	# the auto branch keeps its wider vehicle framing.
	var back := 5.5
	var up := 2.7
	var look_y := 1.45
	if current_auto != null:
		target = current_auto
		# Speed pull-back (issue #154): the chase cam drifts back and up
		# as the machine winds out, so top speed reads fast on screen.
		var speed_ratio := clampf(current_auto.current_speed() / 34.0, 0.0, 1.0)
		back = 12.0 + 5.0 * speed_ratio
		up = 6.5 + 1.8 * speed_ratio
		look_y = 2.5
	var want: Vector3 = target.global_position + target.global_transform.basis.z * back + Vector3(0, up, 0)
	_cam_anchor = _cam_anchor.lerp(want, minf(delta * 4.5, 1.0))
	var look_from := target.global_position + Vector3(0, look_y, 0)
	# Obstruction handling: ray from the target toward the anchor — if static
	# world geometry blocks it, snap the camera in front of the occluder.
	# Pull-in is instant (never see through a wall); the eased anchor swings
	# the camera back out once the line of sight is clear again.
	var pos := _cam_anchor
	if camera.get_world_3d() != null:
		var q := PhysicsRayQueryParameters3D.create(look_from, _cam_anchor)
		q.exclude = [player.get_rid()]
		if current_auto != null:
			q.exclude.append(current_auto.get_rid())
		var hit := camera.get_world_3d().direct_space_state.intersect_ray(q)
		if hit and (hit.collider is StaticBody3D or hit.collider is AnimatableBody3D):
			var clear_len := maxf(look_from.distance_to(hit.position) - 0.4, 0.6)
			pos = look_from + (_cam_anchor - look_from).limit_length(clear_len)
	camera.position = pos
	camera.look_at(look_from)
	# FOV kick at speed (issue #387, the feel gate): the lens widens as
	# the legend sprints or the ride winds out — walk sits at base 75,
	# full sprint adds ~6, top speed caps at +12. Eased, never snapped.
	var speed_now: float = Vector2(player.velocity.x,
			player.velocity.z).length()
	if current_auto != null:
		speed_now = current_auto.current_speed()
	var fov_target: float = 75.0 + clampf((speed_now - 6.5) * 1.2, 0.0, 12.0)
	camera.fov = lerpf(camera.fov, fov_target, clampf(delta * 2.5, 0.0, 1.0))
	# Recoil shake (issue #388): decays fast, applied AFTER the look-at so
	# the aim stays honest — the frame jitters, the aim does not.
	if _shake_amp > 0.002:
		camera.position += Vector3(
				randf_range(-_shake_amp, _shake_amp),
				randf_range(-_shake_amp, _shake_amp) * 0.6,
				0.0)
		_shake_amp = maxf(_shake_amp - delta * 1.8, 0.0)


func _update_day(delta: float) -> void:
	day_t = fmod(day_t + delta / DAY_LEN, 1.0)
	_audio.set_day(day_t)
	var sun_angle: float = sin(day_t * TAU - PI / 2.0)
	var daylight: float = clampf((sun_angle + 0.25) * 1.6, 0.0, 1.0)
	# Amber band around the day/night fold drives the dusk mood (issue 164):
	# sun, haze and sky all lean into it below.
	var dusk: float = clampf(1.0 - absf(daylight - 0.5) * 2.0, 0.0, 1.0)
	# PS2-realism (issue #392), Real India Sprint slice 2 (#433): the noon
	# sun rides lower and harder than a physical noon would — long raking
	# shadows all day, ~1.5x the punch with a leaner ambient fill so the
	# shadow side actually reads, the SA look instead of the soft overhead
	# cartoon light.
	sun.light_energy = (0.38 + daylight * 1.24) * (1.0 - _weather.cloud * 0.55)
	sun.rotation_degrees = Vector3(-14.0 - daylight * 24.0, 40.0, 0.0)
	# Night falls: ambient dims toward a warm-neutral fill so shadows sit
	# cool-amber (never blue), and the shadow map sleeps once the sun stops
	# casting anything worth drawing.
	var env := world_env.environment
	env.ambient_light_energy = lerpf(0.15, 0.32, daylight)
	env.ambient_light_color = AMB_NIGHT.lerp(AMB_DAY, daylight)
	# Dust haze breathes with the day (issue 132): thick warm haze at
	# noon, near-clear warm-neutral haze at night so the lamp pools keep
	# reading amber, and the sun swings golden noon -> amber dusk -> moon.
	# Per-time grade (issue #392): noon sits earthy and desaturated,
	# dusk punches contrast, night drains toward sodium-lamp gloom.
	env.adjustment_saturation = lerpf(0.60, 0.76, daylight)
	env.adjustment_contrast = 1.16 + dusk * 0.14
	env.fog_density = lerpf(FOG_NIGHT, FOG_DAY, daylight) + dusk * 0.0018
	env.fog_light_color = FOG_COL_NIGHT.lerp(FOG_COL_DAY, daylight).lerp(SUN_DUSK, dusk * 0.38)
	# Haze & draw distance (issue #441): after dark the haze leans into
	# the city glow so distant silhouettes fade toward the lit horizon
	# band, noon layers dust between silhouette planes, and the low sun
	# picks up a scatter halo through the dusk band. glow_t is shared
	# with the sky block below.
	var glow_t := clampf(1.0 - daylight * 1.35, 0.0, 1.0)
	env.fog_light_color = env.fog_light_color.lerp(CITY_GLOW, glow_t * 0.45)
	env.fog_aerial_perspective = lerpf(0.22, 0.58, daylight) + dusk * 0.10
	env.fog_sun_scatter = lerpf(0.04, 0.22, daylight) + dusk * 0.33
	env.fog_sky_affect = lerpf(0.46, 0.38, daylight)
	sun.light_color = SUN_NIGHT.lerp(SUN_DAY, daylight).lerp(SUN_DUSK, dusk * 0.75)
	sun.shadow_enabled = _sun_shadows_wanted and daylight > 0.12
	# Dusk falls, the city lights up: window panes start glowing as the sun
	# drops and reach full warm brightness through the night.
	if _win_lit_mat != null:
		_win_lit_mat.emission_energy_multiplier = lerpf(1.9, 0.0,
				clampf(daylight * 1.4, 0.0, 1.0))
	# Vehicle headlamps and taillights ride the same dusk curve (issue
	# #166): parked, driven and ambient traffic all light up at once.
	VehiclesScript.set_lamp_glow(1.0 - clampf(daylight * 1.4, 0.0, 1.0))
	# Shopfront night dressing (issue #265) rides the same dusk curve.
	if _night_shops != null:
		_night_shops.set_night(1.0 - clampf(daylight * 1.4, 0.0, 1.0))
	# Bazaar night dressing (issue #435): stall spill, tube accents and
	# pole lamp pools in the OSM district ride the same dusk curve.
	OsmChandniScript.set_night(1.0 - clampf(daylight * 1.4, 0.0, 1.0))
	# Diwali dressing (issue #263) rides the same dusk curve; the
	# fireworks tick on it after dark.
	if _festival != null:
		var fglow := 1.0 - clampf(daylight * 1.4, 0.0, 1.0)
		_festival.set_night(fglow)
		_festival.tick(delta, fglow)
	# Street lamps join the windows at dusk: real OmniLights under every
	# lamp head, so their warm pools render in every pipeline — the
	# software-GL capture path included (issue #102).
	var lamp_glow := lerpf(2.1, 0.0, clampf(daylight * 1.4, 0.0, 1.0))
	for l in _street_lights:
		l.light_energy = lamp_glow
	# Monument floodlights run hotter than the street lamps (issue #204):
	# uplights and the crest/bud beacons light with the same dusk curve.
	for l in _flood_lights:
		l.light_energy = lamp_glow * 1.8
	for m in _glow_mats:
		m.emission_energy_multiplier = lerpf(2.6, 0.0,
				clampf(daylight * 1.4, 0.0, 1.0))
	# Life patterns (issue #185): shutters, street crowds and chai stalls
	# all ride the same dusk curve so the city breathes as one motion.
	if _daily_life != null:
		_daily_life.tick(day_t, daylight)
	var sky := SKY_NIGHT.lerp(SKY_DAY, daylight)
	sky = sky.lerp(SKY_DUSK, dusk * 0.55)
	sky = sky.lerp(STORM_SKY, _weather.cloud * 0.6)
	if _sky_mat != null:
		_sky_mat.sky_top_color = sky * 0.74
		# Night & neon (issue #435): after dark the horizon keeps a warm
		# city-glow band — the skyline reads against lit streets, not a
		# flat black seam.
		# Haze & draw distance (issue #441): the horizon band leans into
		# the live fog color so fogged skyline geometry meets a matching
		# band instead of a hard sky edge, and the below-horizon half of
		# the sky rides the day cycle — it was pinned to a static day
		# color at build, a pale seam under the night horizon.
		var horizon := sky.lerp(SKY_DUSK, dusk * 0.60)\
				.lerp(CITY_GLOW, glow_t * 0.75)
		_sky_mat.sky_horizon_color = horizon.lerp(env.fog_light_color, 0.30)
		_sky_mat.ground_horizon_color = horizon.lerp(env.fog_light_color, 0.30) * 0.82
		_sky_mat.ground_bottom_color = sky * 0.30
	if _cloud_layer != null:
		_cloud_layer.rotate_y(delta * 0.004)
		var cover := clampf(_weather.cloud * 0.7 + 0.05, 0.0, 1.0)
		var tint := Color(1.0, 1.0, 1.0).lerp(Color(0.32, 0.33, 0.38), 1.0 - daylight * 0.8)
		tint.a = 0.20 + cover * 0.50
		_cloud_mat.albedo_color = tint
	if _playing:
		# Sun-aligned clock (issue #185): day_t 0.5 reads 12:00 under the
		# sun model (full daylight), day_t 0 is midnight — the old +6 h
		# offset showed noon at 18:00.
		var hours: float = fmod(day_t * 24.0, 24.0)
		var hh := int(hours)
		var mm := int((hours - hh) * 60.0)
		_hud_clock.text = "%02d:%02d" % [hh, mm]
		var phase := "Day" if daylight > 0.55 else ("Golden hour" if daylight > 0.2 else "Night")
		_hud_day.text = "Delhi \u00b7 " + phase + " \u00b7 " + _weather.label
		# Midnight wrap (issue #219): rent + the day's ledger card.
		if _prev_day_t >= 0.0 and day_t < _prev_day_t:
			_end_of_day()
		_prev_day_t = day_t


func _apply_wetness() -> void:
	## Storm-darkened, glossy asphalt as the streets soak — and the puddle
	## spots from the road-decal pass gloss up into mirrors (issue #68);
	## skipped when wetness has not moved enough to matter.
	var w := _weather.wetness
	if absf(w - _applied_wet) < 0.02:
		return
	_applied_wet = w
	if _road_mat == null:
		return
	_road_mat.albedo_color = ROAD_TINT_DRY.lerp(ROAD_TINT_WET, w)
	_road_mat.roughness = 1.0 - 0.62 * w
	_road_mat.metallic = 0.28 * w
	RoadsScript.set_wetness(w)


func _on_thunder(strength: float) -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash.color = Color(0.93, 0.96, 1.0, clampf(strength, 0.2, 0.7))
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash, "color:a", 0.0, 0.5)
	get_tree().create_timer(0.6).timeout.connect(_audio.thunder)


# ---------------------------------------------------------------- health

func _pickup_spots() -> Array:
	## Issue #388: crate/kid/vest stations — hand-placed on the road
	## network near the landmarks players actually cross. Session-only.
	return [
		{"kind": "pistol", "pos": Vector3(6.0, 0.0, 12.0)},
		{"kind": "pistol", "pos": Vector3(-40.0, 0.0, 6.0)},
		{"kind": "smg", "pos": Vector3(52.0, 0.0, 6.0)},
		{"kind": "smg", "pos": Vector3(6.0, 0.0, -80.0)},
		{"kind": "health", "pos": Vector3(-98.0, 0.0, 6.0)},
		{"kind": "health", "pos": Vector3(144.0, 0.0, 6.0)},
		{"kind": "health", "pos": Vector3(6.0, 0.0, -190.0)},
		{"kind": "armor", "pos": Vector3(98.0, 0.0, 6.0)},
		{"kind": "armor", "pos": Vector3(-144.0, 0.0, 6.0)},
	]


func _on_pickup_granted(kind: String, amount: int) -> void:
	## Street crates (issue #388): rounds land in the pools, vests on
	## the body, kits in the pool.
	match kind:
		"health":
			_health.heal(float(amount))
		"armor":
			_health.grant_armor(float(amount))
		_:
			if _weapons != null:
				_weapons.grant_ammo(kind, amount)


func _on_armor_changed(armor: float) -> void:
	## Vest rail (issue #388): visible while charged, the fill draining
	## with every absorbed round.
	if _hud_armor_bg == null:
		return
	var on := armor > 0.5
	_hud_armor_bg.visible = on
	_hud_armor_fill.visible = on
	_hud_armor_fill.size.x = 216.0 * clampf(
			armor / HealthScript.MAX_ARMOR, 0.0, 1.0)


func _sleep_at_home(cmd := "sleep") -> void:
	## Safehouse bed (issue #394): fade out, jump to the chai-cart hour,
	## heal to full, checkpoint. The day ledger still fires at its own
	## midnight — sleeping skips the night, not the books.
	if _fade == null:
		return
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.5)
	tw.tween_callback(func() -> void:
		day_t = SafehouseScript.MORNING
		_prev_day_t = day_t
		if _health != null:
			_health.heal(200.0)
		_show_toast("SLEPT TILL MORNING · right as rain")
		_autosave_silent())
	tw.tween_property(_fade, "color:a", 0.0, 0.6)

func _arms_grant(kind: String) -> void:
	## Arms counter stock (issue #394): rounds land in the pools, vests
	## on the body — same grants as the street crates.
	match kind:
		"armor":
			if _health != null:
				_health.grant_armor(50.0)
		_:
			if _weapons != null:
				_weapons.grant_ammo(kind, 12 if kind == "pistol" else 40)

func _on_peds_knocked(count: int) -> void:
	## Audio identity (issue #395): a batch of knockdowns within
	## earshot draws the yelp — one voice per event, never a chorus.
	if _audio == null or player == null or count <= 0:
		return
	_audio.ped_yelp()

func _combat_shake(strength: float) -> void:
	## Issue #388: recoil kick — a short camera jitter that decays in
	## _update_camera. Capped so an SMG burst never turns into soup.
	_shake_amp = minf(_shake_amp + strength, 0.5)


func _on_health_changed(hp: float, max_hp: float) -> void:
	var ratio: float = hp / max_hp
	_hud_hp_fill.size.x = 214.0 * ratio
	_hud_hp_fill.color = Color(1.0, 0.25, 0.2).lerp(Color(0.25, 0.85, 0.3), ratio)
	_hud_hp_text.text = "HP %d" % int(ceilf(hp))


func _on_stars_changed(s: int) -> void:
	_minimap.set_wanted(s)
	if s <= 0:
		_hud_stars.set_stars(0)
		_hud_stars.modulate.a = 1.0
		if _last_stars > 0:
			_show_toast("HEAT LOST  ·  clean again")
			_chase.set_stars(0)
			# No resolve sting on the busted path — the arrest sting
			# owns that beat (issue #226).
			if not _dead:
				_chase.cleared()
				if _chase_radio_paused:
					_chase_radio_paused = false
					_radio.set_active(true)
		_last_stars = 0
		return
	_hud_stars.set_stars(s)
	_chase.set_stars(s)
	if bool(_radio.get("_active")):
		# Wanted music takes the head unit until the heat is gone.
		_chase_radio_paused = true
		_radio.set_active(false)
	if s > _last_stars:
		# Escalation pulse (issue #154): the HUD bucks when heat rises.
		_hud_stars.pivot_offset = _hud_stars.size / 2.0
		_hud_stars.scale = Vector2(1.6, 1.6)
		var t := create_tween()
		t.tween_property(_hud_stars, "scale", Vector2.ONE, 0.35) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if s >= 3 and s < 5:
				_show_toast("3-STAR HEAT  ·  roadblocks going up — watch the road ahead")
		elif s >= 5:
				_show_toast("%d-STAR HEAT  ·  the swarm is out — every jeep in the district" % s)
	_last_stars = s


func _on_spiked() -> void:
	## Rolled over a roadblock spike strip (issue #188): tyres shred —
	## the ride keeps limping, but at half pace and no pickup.
	if current_auto != null:
		current_auto.tyre_burst(7.0)
		current_auto.hit_bump(1.0)
	_on_bump_hit(1.0)
	_show_toast("SPIKE STRIP  ·  tyres shredded — grip gone")


func _on_roadblock_crash() -> void:
	## Ploughed through a parked jeep post at speed (issue #188): the post
	## scatters, the bodywork pays for it.
	if not _dead:
		_health.damage(9.0)
	if current_auto != null:
		current_auto.hit_bump(1.0)
	_on_bump_hit(1.0)
	_show_toast("SMASHED THE ROADBLOCK  ·  bodywork screaming")


func _on_stars_escaping(active: bool) -> void:
	_stars_escaping = active


func _tick_paan_bribe(_delta: float) -> void:
	## Paan-shop bribe (issue #188): carrying heat near a counter, paisa in
	## pocket — press [B] and the heat disappears. After a fix the network
	## stays hot for the cooldown, so one chase can't be bribed away twice.
	## Issue #398: rides the prompt bus at escape priority (audit U1) —
	## it outranks every browsing prompt instead of fighting them at
	## its own offset.
	if _prompt_bus == null or _police == null or not _playing or _dead:
		return
	if _police.stars() < 1:
		_prompt_bus.retract("paan")
		return
	var p: Vector3 = player.global_position
	var near := false
	for shop in _paan_shops:
		if Vector2(p.x - shop.x, p.z - shop.z).length() < 7.0:
			near = true
			break
	if not near or not player.controls_enabled:
		_prompt_bus.retract("paan")
		return
	for d in get_tree().get_nodes_in_group("dialogue"):
		if d.is_running():
			_prompt_bus.retract("paan")
			return
	var cd: float = _police.bribe_cooldown_remaining()
	if cd > 0.0:
		_prompt_bus.post("paan", "PAAN SHOP  ·  network hot — %ds"
				% int(ceil(cd)), PromptBus.PRIO_ESCAPE)
		return
	var cost: int = _police.bribe_cost()
	var text := "PAAN SHOP  ·  BRIBE Rs %d  ·  [B]" % cost
	if _missions.cash < cost:
		# The old red tint (audit: unreadable mint-on-awning anyway) —
		# now the shortfall rides the text itself.
		text = "PAAN SHOP  ·  BRIBE Rs %d  ·  [B] — short Rs %d" \
				% [cost, cost - _missions.cash]
	_prompt_bus.post("paan", text, PromptBus.PRIO_ESCAPE)
	if Input.is_action_just_pressed("bribe"):
		if _missions.spend(cost):
			_police.bribe()
			_show_toast("PAAN SHOP  ·  Rs %d crossed palms — heat gone" % cost)
			_prompt_bus.retract("paan")
		else:
			_show_toast("Not enough paisa — Rs %d needed" % cost)


func _on_stamina_changed(fraction: float) -> void:
	## Sprint stamina (issue #154): cyan while burning, red while winded.
	if fraction >= 0.999:
		_hud_stam_bg.visible = false
		_hud_stam_fill.visible = false
		return
	_hud_stam_bg.visible = true
	_hud_stam_fill.visible = true
	_hud_stam_fill.size.x = 214.0 * fraction
	_hud_stam_fill.color = Color(0.95, 0.35, 0.25) if fraction < 0.3 \
			else Color(0.30, 0.85, 1.0)


func _on_mission_completed(_title: String, _reward: int) -> void:
	## Issue #271: any completed job ticks the checklist's first-job goal.
	if _onboarding != null:
		_onboarding.note_job()
	## Mission complete sting (issue #209): the score suite's bright
	## sitar variation of the reward arpeggio (issue #154's plain
	## _audio.jingle() is retired from this beat).
	_score.mission_result(true)


func _on_mission_failed(_title: String) -> void:
	## Mission fail sting (issue #209): the falling minor figure —
	## the toast says the job's gone, the score agrees.
	_score.mission_result(false)
	# Money and mission progress just changed — checkpoint immediately
	# (issue 169) so a finished job is never lost to a refresh.
	_autosave_silent()


func _on_payoff_unlocked(_kind: String, label: String) -> void:
	## Legend finale payoff (issue #264): a closing chain just landed —
	## apply the world/economy effects, announce, and checkpoint so the
	## unlock survives a refresh.
	_apply_legend_payoffs()
	_show_toast("PAYOFF UNLOCKED  ·  " + label)
	_autosave_silent()


func _apply_legend_payoffs() -> void:
	## Idempotent — safe on load and on unlock. Economy flags first,
	## then the payoff looks land on the rack, then the dhaba sign.
	var pay: Dictionary = _missions.payoffs
	_courier.set_franchise(bool(pay.get("franchise", false)))
	_police.set_respect(bool(pay.get("respect", false)))
	if bool(pay.get("franchise", false)):
		_wardrobe.unlock_look("riya", "franchise")
	if bool(pay.get("respect", false)):
		_wardrobe.unlock_look("monty", "goldchain")
	if bool(pay.get("dhaba_empire", false)):
		_ensure_dhaba_sign()


func _ensure_dhaba_sign() -> void:
	## Dhaba Empire payoff prop (issue #264): Sardar Ji's stand grows a
	## permanent name board — saffron beveled panel on round lathe
	## poles, dark trim bars, a warm bulb strip and an arc-shell canopy.
	## Pure de-box vocabulary (bevels, lathes, arc shells — no flat-face
	## boxes); runs at payoff time and again on every carrying load.
	if get_node_or_null(NodePath("DhabaEmpireSign")) != null:
		return
	var y := RoadsScript.CURB_H
	var b := MeshTools.new()
	var pole := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0),
			Vector2(0.05, 3.1), Vector2(0.0, 3.1)])
	for px in [-1.3, 1.3]:
		b.add_lathe(pole, Vector3(6.0 + px, y, 65.7),
				Color(0.30, 0.21, 0.14), MeshTools.FINISH_MATTE, 8)
	b.add_bev_box(Vector3(3.0, 0.64, 0.09),
			Vector3(6.0, y + 2.74, 65.7), 0.03,
			Color(0.95, 0.52, 0.10), MeshTools.FINISH_SATIN)
	for ty in [2.40, 3.08]:
		b.add_bev_box(Vector3(3.1, 0.09, 0.11),
				Vector3(6.0, y + ty, 65.7), 0.02,
				Color(0.15, 0.09, 0.05), MeshTools.FINISH_MATTE)
	var bulb := CylinderMesh.new()
	bulb.top_radius = 0.05
	bulb.bottom_radius = 0.05
	bulb.height = 0.13
	for i in 7:
		b.add_mesh(bulb, Transform3D(Basis(),
				Vector3(6.0 - 1.2 + i * 0.4, y + 3.28, 65.7)),
				Color(1.0, 0.84, 0.52), MeshTools.FINISH_GLOSS)
	b.add_arc_shell(3.2, 0.6, 0.09, Vector3(6.0, y + 3.14, 65.7),
			Color(0.82, 0.24, 0.08), MeshTools.FINISH_MATTE, 6)
	var node := b.build_node()
	if node == null:
		return
	node.name = "DhabaEmpireSign"
	add_child(node)


func _on_health_damaged(_amount: float) -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash.color.a = 0.45
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash, "color:a", 0.0, 0.4)


func _on_landed_hard(impact: float) -> void:
	if _health != null and not _dead:
		_health.damage(clampf((impact - 14.0) * 3.0, 5.0, 50.0))


func _build_landmarks() -> void:
	_landmarks = [
		{"name": "Connaught Place", "center": _block_center(5, 5), "spawn": _block_center(5, 5) + Vector3(14.0, 1.0, 14.0)},
		{"name": "India Gate", "center": _block_center(5, 3), "spawn": _block_center(5, 3) + Vector3(8.0, 1.0, 15.0)},
		{"name": "Purani Dilli Fort", "center": _block_center(3, 7), "spawn": _block_center(3, 7) + Vector3(0.0, 1.0, 13.5)},
		{"name": "Chandni Chowk", "center": _block_center(2, 7),
				"spawn": _block_center(2, 7) + Vector3(4.0, 1.0, 0.0)},
		{"name": "Neighbourhood Park", "center": _block_center(8, 2), "spawn": _block_center(8, 2) + Vector3(0.0, 1.0, 12.0)},
		{"name": "Police Station", "center": _block_center(7, 5), "spawn": _block_center(7, 5) + Vector3(0.0, 1.0, 14.0), "police": true},
		{"name": "Hauz Khas", "center": _block_center(2, 8), "spawn": _block_center(2, 8) + Vector3(14.0, 1.0, 0.0)},
		{"name": "Yamuna Ghats", "center": _block_center(9, 8), "spawn": _block_center(9, 8) + Vector3(-15.0, 1.0, 12.0)},
		{"name": "Railway Station", "center": _block_center(5, 0), "spawn": _block_center(5, 0) + Vector3(-10.5, 1.0, 14.0)},
		{"name": "Victory Gate", "center": _block_center(9, 1), "spawn": _block_center(9, 1) + Vector3(0.0, 1.0, 13.0), "icon": "arch"},
		{"name": "Lotus Court", "center": _block_center(1, 9), "spawn": _block_center(1, 9) + Vector3(13.0, 1.0, 0.0), "icon": "lotus"},
	]

func _build_street_lights() -> void:
	## Night lighting (issue #102): one lamp by every landmark wake-up
	## spot plus three down the Chandni Chowk market lane. Posts and heads
	## each draw as a single shared MultiMesh; every lamp carries a real
	## OmniLight3D so its warm pool renders in every pipeline — the
	## software-GL capture path included, where emissive windows alone can
	## read as flat dark.
	for lm in _landmarks:
		var sp: Vector3 = lm["spawn"]
		var d := sp - Vector3(lm["center"])
		d.y = 0.0
		if d.length() < 0.5:
			d = Vector3(1.0, 0.0, 0.0)
		d = d.normalized() * 3.0
		_add_lamp(Vector3(sp.x + d.x, 0.0, sp.z + d.z))
	var cc := _block_center(4, 7)
	var street := cc.x + 6.0
	var lane: Array[Vector3] = [
		Vector3(street - 4.5, 0.0, cc.z - 6.5),
		Vector3(street + 4.5, 0.0, cc.z + 1.0),
		Vector3(street - 4.5, 0.0, cc.z + 14.5),
	]
	for p in lane:
		_add_lamp(p)


func _build_paan_shops() -> void:
	## Paan counters (issue #188): the bribe network — four roadside stalls
	## at the busiest corners. Procedural wood-and-glass carts with a deep
	## green PAAN board; the bribe prompt only wakes while heat is on.
	var spots: Array[Vector3] = [
		_block_center(4, 7) + Vector3(12.0, 0.0, -10.0),
		_block_center(5, 5) + Vector3(-16.0, 0.0, 12.0),
		_block_center(2, 8) + Vector3(-14.0, 0.0, -10.0),
		_block_center(5, 0) + Vector3(12.0, 0.0, 10.0),
	]
	for spot in spots:
		_paan_shops.append(spot)
		_add_paan_shop(spot)


func _add_paan_shop(pos: Vector3) -> void:
	## One counter (issue #293 CC0 street slice): the Quaternius
	## furniture table is the counter body with the glass display on
	## top and KayKit crate stacks of betel stock flanking it; poles,
	## green signboard and the PAAN label stay from the original
	## design. Purely decorative + a bribe spot — no collider, exactly
	## like the primitive counter it replaces, so the paan-eater pause
	## behavior is untouched (interiors2 owns the walk-in shop and its
	## colliders). CC0: assets/props/furniture/LICENSE.txt,
	## assets/props/marketgoods/LICENSE.txt, LICENSES.md.
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	if _paan_table_mesh == null:
		_paan_table_mesh = load(
				"res://assets/props/furniture/Table.obj") as Mesh
	var top := 0.95
	if _paan_table_mesh != null:
		var tm := MeshInstance3D.new()
		tm.mesh = _paan_table_mesh
		tm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tm.transform = Transform3D(Basis(Vector3.UP, 0.35), Vector3.ZERO)
		root.add_child(tm)
		top = 0.72
	else:
		root.add_child(_static_box(Vector3(1.9, 0.95, 0.85),
				Color(0.42, 0.28, 0.16), Vector3(0, 0.48, 0)))
	root.add_child(_paan_glass(top))
	if _paan_crate_mesh == null:
		_paan_crate_mesh = ClutterScript._kaykit_stack(
				"res://assets/props/marketgoods/crate.gltf")
	if _paan_crate_mesh != null:
		for side: float in [-1.35, 1.35]:
			var mi := MeshInstance3D.new()
			mi.mesh = _paan_crate_mesh
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.transform = Transform3D(
					Basis(Vector3.UP, 0.22 * signf(side)),
					Vector3(side, 0.0, 0.3 if side > 0.0 else -0.25))
			root.add_child(mi)
	else:
		# Issue #392: dusty olive shrubs to match the muted canopy.
		root.add_child(_static_box(Vector3(0.55, 0.3, 0.4),
				Color(0.22, 0.36, 0.19), Vector3(1.35, 0.15, 0.3)))
		root.add_child(_static_box(Vector3(0.55, 0.3, 0.4),
				Color(0.20, 0.34, 0.17), Vector3(-1.35, 0.15, -0.25)))
	root.add_child(_static_box(Vector3(0.12, 2.6, 0.12),
			Color(0.35, 0.22, 0.12), Vector3(1.0, 1.3, -0.5)))
	root.add_child(_static_box(Vector3(0.12, 2.6, 0.12),
			Color(0.35, 0.22, 0.12), Vector3(-1.0, 1.3, -0.5)))
	root.add_child(_static_box(Vector3(2.2, 0.62, 0.1),
			Color(0.05, 0.38, 0.14), Vector3(0, 2.6, -0.5)))
	var sign := Label3D.new()
	sign.text = "PAAN"
	sign.font_size = 40
	sign.modulate = Color(0.95, 1.0, 0.9)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.position = Vector3(0, 2.6, -0.42)
	root.add_child(sign)


func _paan_glass(top: float) -> MeshInstance3D:
	## Glass display case sitting on the counter top — procedural by
	## design: it is the signature piece of a Delhi paan counter and no
	## CC0 pack ships a display case. Alpha glass, no collider.
	var glass := _static_box(Vector3(1.0, 0.28, 0.62),
			Color(0.75, 0.92, 0.95, 0.55), Vector3(0, top + 0.16, 0))
	glass.get_active_material(0).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return glass


func _static_box(size: Vector3, color: Color, pos: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	bm.material = mat
	m.mesh = bm
	m.position = pos
	return m
	var pole := BoxMesh.new()
	pole.size = Vector3(0.18, 5.4, 0.18)
	pole.material = MeshTools.shared_material(Color(0.22, 0.26, 0.24))
	_add_mm(pole, _lamp_pole_xfs)
	var head := BoxMesh.new()
	head.size = Vector3(0.6, 0.3, 0.6)
	head.material = MeshTools.shared_material(Color(0.98, 0.9, 0.7))
	_add_mm(head, _lamp_head_xfs)

func _add_lamp(pos: Vector3) -> void:
	## One straight post lamp: dark pole, warm head, OmniLight tucked
	## just under the head. Light energy follows _update_day's dusk curve.
	_lamp_pole_xfs.append(Transform3D(Basis(), pos + Vector3(0.0, 2.7, 0.0)))
	_lamp_head_xfs.append(Transform3D(Basis(), pos + Vector3(0.0, 5.35, 0.0)))
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0.0, 5.1, 0.0)
	light.light_color = Color(1.0, 0.74, 0.42)
	light.omni_range = 24.0
	light.light_energy = 0.0
	add_child(light)
	_street_lights.append(light)


func _nearest_landmark(pos: Vector3) -> Dictionary:
	var best: Dictionary = _landmarks[0]
	var best_d := INF
	for lm in _landmarks:
		var flat := Vector2(pos.x - lm.center.x, pos.z - lm.center.z)
		if flat.length() < best_d:
			best_d = flat.length()
			best = lm
	return best


func _on_died() -> void:
	if _police != null and _police.stars() > 0:
		_start_busted_flow()
		return
	_dead = true
	_taxi.drop_fare("knocked out")
	_courier.drop_parcel("knocked out")
	if _police != null:
		_police.reset()
	if _missions != null:
		_missions.abort_active("You went down")
	if current_auto != null:
		current_auto.driver_inside = false
		current_auto = null
		player.visible = true
		_radio_off()
		_audio.engine_stop()
	if _metro_riding or _metro_wait >= 0:
		_metro_clear_ride()
	player.controls_enabled = false
	var lm := _nearest_landmark(player.global_position)
	_busted_card.show_wasted()
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.7)
	tw.tween_callback(_do_respawn.bind(lm))
	tw.tween_interval(1.0)
	tw.tween_property(_fade, "color:a", 0.0, 0.9)
	tw.tween_callback(_respawn_done)
	tw.tween_interval(1.5)
	tw.tween_callback(_clear_invuln)


func _do_respawn(lm: Dictionary) -> void:
	_busted_card.hide_card()
	_hud_msg.visible = true
	_health.invulnerable = true
	_health.respawn_reset()
	player.global_position = lm.spawn
	player.velocity = Vector3.ZERO
	_cam_anchor = player.global_position + player.global_transform.basis.z * 10.0 + Vector3(0, 6, 0)
	_hud_msg.text = "Back on your feet \u00b7 " + String(lm.name)


func _respawn_done() -> void:
	_hud_msg.visible = false
	_busted_card.hide_card()
	_dead = false
	player.controls_enabled = true
	if _missions != null:
		_missions.resume()


func _clear_invuln() -> void:
	if _health != null:
		_health.invulnerable = false


# ---------------------------------------------------------------- busted

func _on_arrested() -> void:
	_start_busted_flow()


func _start_busted_flow() -> void:
	## BUSTED: surrounded while wanted, or down with heat on you. Fine out
	## of the mission wallet, heat cleared, respawn outside the thana.
	if _dead:
		return
	_dead = true
	_chase.busted()
	var stars := 1
	if _police != null:
		stars = maxi(_police.stars(), 1)
		_police.reset()
	var fine := 0
	if _missions != null:
		fine = _missions.charge_fine(100 * stars)
		_missions.abort_active("you got busted")
	if current_auto != null:
		current_auto.driver_inside = false
		current_auto = null
		player.visible = true
		_radio_off()
		_audio.engine_stop()
	if _metro_riding or _metro_wait >= 0:
		_metro_clear_ride()
	player.controls_enabled = false
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash.color = Color(0.20, 0.35, 0.95, 0.45)
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash, "color:a", 0.0, 0.6)
	_busted_card.show_busted(stars, fine)
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.7)
	tw.tween_callback(_do_busted_respawn.bind(fine))
	tw.tween_interval(1.0)
	tw.tween_property(_fade, "color:a", 0.0, 0.9)
	tw.tween_callback(_respawn_done)
	tw.tween_interval(1.5)
	tw.tween_callback(_clear_invuln)


func _do_busted_respawn(fine: int) -> void:
	_busted_card.hide_card()
	_hud_msg.visible = true
	_taxi.drop_fare("busted")
	_courier.drop_parcel("busted")
	var station := _police_station()
	_health.invulnerable = true
	_health.respawn_reset()
	player.global_position = station
	player.velocity = Vector3.ZERO
	_cam_anchor = player.global_position + player.global_transform.basis.z * 10.0 + Vector3(0, 6, 0)
	_hud_msg.text = "RELEASED \u00b7 Rs %d fine" % fine if fine > 0 else "RELEASED \u00b7 pockets empty"


func _police_station() -> Vector3:
	for lm in _landmarks:
		if bool(lm.get("police", false)):
			return lm["spawn"]
	return _landmarks[0]["spawn"]


# ---------------------------------------------------------------- save/load

var _autosave_t := 0.0
const AUTOSAVE_INTERVAL := 90.0

func _save_game() -> void:
	var data := _collect_save()
	if data.is_empty():
		return
	if SaveGame.write(data):
		_show_toast("GAME SAVED")
		# Issue #271: a player-triggered save ticks the checklist's
		# save goal (the silent 90 s autosave deliberately does not).
		if _onboarding != null:
			_onboarding.note_save()
	else:
		_show_toast("SAVE FAILED")


func _autosave_silent() -> void:
	## Checkpoint save with no toast — the autosave clock, pause open and
	## quit-to-title all ride this so progress survives a browser
	## refresh (issue 169).
	var data := _collect_save()
	if data.is_empty():
		return
	SaveGame.write(data)


func _collect_save() -> Dictionary:
	if not _playing or player == null or not is_instance_valid(player) \
			or _health == null or _missions == null:
		return {}
	# Local transform == world transform here (main sits at the origin),
	# and .position stays readable during teardown, unlike the global_
	# getters which error out on the quit-time save path.
	var pos := player.position
	var heading := player.rotation.y
	if current_auto != null:
		pos = current_auto.position
		heading = current_auto.rotation.y
	if _metro_riding or _metro_wait >= 0:
		# Never persist a ride: savers step out at the gate they used.
		var gi := _metro_board_idx if _metro_riding else _metro_wait
		pos = _metro.alight_pos(gi)
		heading = PI / 2.0
	var data := {
		"character": String(Game.selected_character.get("id", "")),
		"cash": _missions.cash,
		"hp": _health.hp,
		"pos": [pos.x, pos.y, pos.z],
		"heading": heading,
		"day_t": day_t,
		"missions_completed": _missions.completed,
		"respect": _missions.respect,
		"safehouse": _safehouse != null and _safehouse.owned(),
		"day_ledger": _missions.ledger_snapshot(),
		"legend_payoffs": _missions.payoffs_snapshot(),
	}
	# Per-character snapshots so everyone's wallet, health and last spot
	# survive a save/load cycle, not just the current lead.
	var chars := {}
	var cur := String(Game.selected_character.get("id", ""))
	chars[cur] = {"hp": _health.hp, "cash": _missions.cash, "heading": heading,
		"pos": [pos.x, pos.y, pos.z]}
	for id in _char_states:
		if String(id) == cur:
			continue
		var st: Dictionary = _char_states[id]
		var p: Vector3 = st["pos"]
		chars[String(id)] = {"hp": float(st["hp"]), "cash": int(st["cash"]),
			"heading": float(st["heading"]), "pos": [p.x, p.y, p.z]}
	data["chars"] = chars
	data["wardrobe"] = _wardrobe.snapshot()
	# Garage (issue #347): owned rides + the selected one ride the save.
	data["garage"] = _garage.snapshot()
	# Issue #271: checklist state rides every save; {} means the card
	# never activated (pre-#271 saves keep that shape forever).
	if _onboarding != null and is_instance_valid(_onboarding):
		data["onboarding"] = _onboarding.snapshot()
	return data


func _apply_save(save: Dictionary) -> void:
	# Worn wardrobe first (issue #223) — the rebuild below re-dresses the
	# live model if the save carries outfits.
	_wardrobe.restore(save.get("wardrobe", {}))
	# Garage (issue #347): restore() is junk-tolerant; pre-slice-2 saves
	# simply carry no key and start with an empty garage.
	var garage_saved = save.get("garage", {})
	if typeof(garage_saved) == TYPE_DICTIONARY:
		_garage.restore(garage_saved)
	if not save.get("wardrobe", {}).is_empty():
		player.swap_character(_wardrobe.dress_def(Game.selected_character))
	day_t = clampf(float(save.get("day_t", day_t)), 0.0, 1.0)
	_prev_day_t = day_t
	_health.restore(float(save.get("hp", 100.0)))
	var missions_done = save.get("missions_completed", {})
	# Respect (issue #393): standing rides the save next to the wallet.
	_missions.respect = int(save.get("respect", 0))
	if typeof(missions_done) != TYPE_DICTIONARY:
		missions_done = {}
	_missions.restore(int(save.get("cash", 0)), missions_done)
	var ledger_saved = save.get("day_ledger", {})
	if typeof(ledger_saved) == TYPE_DICTIONARY:
		_missions.restore_ledger(ledger_saved)
	# Legend finale payoffs (issue #264): re-arm the unlock flags, then
	# apply the world/economy effects on top (sign, streak cap, heat
	# discount, payoff looks).
	var payoffs_saved = save.get("legend_payoffs", {})
	if typeof(payoffs_saved) == TYPE_DICTIONARY:
		_missions.restore_payoffs(payoffs_saved)
	_apply_legend_payoffs()
	var chars = save.get("chars", {})
	if typeof(chars) == TYPE_DICTIONARY:
		for id in chars:
			var c: Dictionary = chars[id]
			var raw_c = c.get("pos", [])
			if typeof(raw_c) != TYPE_ARRAY or raw_c.size() != 3:
				continue
			_char_states[String(id)] = {
				"pos": Vector3(float(raw_c[0]), maxf(float(raw_c[1]), 1.0), float(raw_c[2])),
				"heading": float(c.get("heading", 0.0)),
				"hp": clampf(float(c.get("hp", 100.0)), 1.0, 100.0),
				"cash": maxi(int(c.get("cash", 0)), 0),
			}
	var pos := player.global_position
	var raw = save.get("pos", [])
	if typeof(raw) == TYPE_ARRAY and raw.size() == 3:
		pos = Vector3(float(raw[0]), maxf(float(raw[1]), 1.0), float(raw[2]))
	player.global_position = pos
	player.rotation.y = float(save.get("heading", 0.0))
	player.velocity = Vector3.ZERO
	_cam_anchor = player.global_position + player.global_transform.basis.z * 10.0 + Vector3(0, 6, 0)
	_show_toast("WELCOME BACK  ·  GAME LOADED")


func _exit_tree() -> void:
	## Last-resort save when the process ends without a window-close
	## signal (belt-and-braces alongside close_requested).
	var data := _collect_save()
	if not data.is_empty():
		SaveGame.write(data)


func _on_waypoint_chosen(p: Vector3) -> void:
	_waypoint = p
	_minimap.set_waypoint(p)
	_show_toast("Waypoint set — follow the gold chevron")


func _on_waypoint_cleared() -> void:
	_waypoint = Vector3.INF
	_minimap.set_waypoint(Vector3.INF)
	_show_toast("Waypoint cleared")


func _end_of_day() -> void:
	## Midnight (issue #219): auto-stand rent off the top, then the
	## day's books on a card. A shortfall warns — never health, never
	## death.
	var books: Dictionary = _missions.day_close(int(AUTO_STAND_RENT))
	_show_ledger_card(books)
	if int(books["shortfall"]) > 0:
		_show_toast("RENT SHORTFALL \u00b7 Rs %d short — the stand took what you had" % int(books["shortfall"]))


func _show_ledger_card(books: Dictionary) -> void:
	## End-of-day ledger (issue #219): earnings by source, rent, wallet
	## after — one glance, then it fades itself out.
	if _ledger_card == null:
		_ledger_card = _build_ledger_card()
	var names := {"missions": "Missions", "fares": "Fares", "finds": "Finds"}
	var lines: Array[String] = []
	var total := 0
	for src in ["missions", "fares", "finds"]:
		var amt := int(books["sources"].get(src, 0))
		total += amt
		lines.append("%s  Rs %d" % [String(names[src]), amt])
	lines.append("Earned  Rs %d" % total)
	lines.append("Rent  -Rs %d" % int(books["rent"]))
	lines.append("Wallet  Rs %d" % _missions.cash)
	(_ledger_card.get_node("Cols/Body") as Label).text = "\n".join(lines)
	_ledger_card.visible = true
	_ledger_card.modulate.a = 1.0
	if _ledger_tween != null and _ledger_tween.is_valid():
		_ledger_tween.kill()
	_ledger_tween = create_tween()
	_ledger_tween.tween_interval(6.0)
	_ledger_tween.tween_property(_ledger_card, "modulate:a", 0.0, 0.8)
	_ledger_tween.tween_callback(func() -> void: _ledger_card.visible = false)


func _build_ledger_card() -> Control:
	var layer := CanvasLayer.new()
	layer.layer = 13
	add_child(layer)
	var panel := PanelContainer.new()
	# Issue #398: the one dark-card panel (audit U-consistency) — same
	# radius, border and padding family as the onboarding and controls
	# cards instead of its own one-off stylebox.
	panel.add_theme_stylebox_override("panel", UiStyle.panel())
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	panel.offset_top = 130.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.name = "Cols"
	panel.add_child(box)
	var title := Label.new()
	title.text = "DAY'S BOOKS"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var body := Label.new()
	body.name = "Body"
	body.add_theme_font_size_override("font_size", 15)
	body.add_theme_color_override("font_color", Color(1.0, 0.93, 0.8))
	box.add_child(body)
	panel.visible = false
	layer.add_child(panel)
	return panel


func _show_toast(text: String) -> void:
	## Issue #398: the bus owns the toast slot (one styling, entry/exit
	## animation, one place — audit U5/U18). Kept as main's public face
	## because dozens of call sites and the capture harness use it.
	if _prompt_bus == null:
		return
	_prompt_bus.say(text)


func _character_by_id(id: String) -> Dictionary:
	for def in Game.CHARACTERS:
		if String(def["id"]) == id:
			return def
	return {}
