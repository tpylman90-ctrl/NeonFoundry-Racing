extends Node3D

const FORGE_SITES = preload("res://scripts/world/forge_sites.gd")
const FLIGHT: = preload("res://scripts/world/hover_flight.gd")
const OFFTRAIL := preload("res://scripts/world/offtrail_gear.gd")
const DUNBAR := "dunbar_fieldhand_c3"
const FRONT_MENU: = "res://scenes/menu/LaunchMenu.tscn"
const B2_FREE_DRIVE_CRAFT := "b2_terrain"
const EXOTIC_TEST_CRAFT := "axiom_codex_helix"
const LAB_START: = Vector2(1050, 2545)
const SKY_DAY: = preload("res://assets/city/landscape/foundry_day.jpg")
const SKY_DUSK: = preload("res://assets/city/landscape/foundry_dusk.jpg")
const METRO: = preload("res://scripts/world/metro_plan.gd")
const REGION: = preload("res://scripts/world/region_plan.gd")
const TRIAL: = preload("res://scripts/world/region_trial.gd")
const GRAPHICS_TEST: = preload("res://scripts/world/graphics_test.gd")
const CITY_PLAN: = preload("res://scripts/world/city_layout.gd")
const MAP: = preload("res://scripts/world/practice_world.gd")
const CATALOG: = preload("res://scripts/market/catalog.gd")
const PROFILE: = preload("res://scripts/market/progress.gd")
const SERVICE := preload("res://scripts/market/service_jobs.gd")
const CONTRACT: = preload("res://scripts/market/courier.gd")
const SHOP: = preload("res://scripts/market/shop_panel.gd")
const SHOP_WORLD: = preload("res://scripts/market/street_shops.gd")
const HOME: = preload("res://scripts/housing/home_catalog.gd")
const HOME_ROOM: = preload("res://scripts/housing/home_room.gd")
const HOME_FRONT: = preload("res://scripts/housing/home_frontage.gd")
const HOME_PANEL: = preload("res://scripts/housing/home_panel.gd")
const STREET_FEED: = preload("res://scripts/housing/street_feed.gd")
const SHOP_TRANSITION: = preload("res://scripts/market/shop_transition.gd")
const INTERIOR: = preload("res://scripts/market/shop_interior.gd")
const DECOR: = preload("res://scripts/market/garage_decor.gd")
const LIBRARY_CRAFT: = preload("res://scripts/world/library_craft.gd")
const FORGE_07: = preload("res://scripts/world/forge07_craft.gd")
const VIOLET: = preload("res://scripts/world/violet_craft.gd")
const KITE: = preload("res://assets/craft/Kite_S2.glb")
const DUSK: = preload("res://scripts/world/city_dusk.gd")
const FRAME_DIAGNOSTICS: = preload("res://scripts/world/frame_diagnostics.gd")
const MINIMAP: = preload("res://scripts/world/city_minimap.gd")
const WORLD_ATLAS := preload("res://scripts/world/world_map_popup.gd")
const STARTER_VISUAL: = preload("res://assets/craft/Yardbird_01.glb")
const PARK: = Vector3(0, 0.65, - 0.46)
const EXIT: = Vector3(-1.45, 0.89, 1.2)
const TOP_SPEED: = 42.0

@onready var player: CharacterBody3D = $Player
@onready var walk_controls: Node2D = $TouchControls
var world: Node3D
var craft: = CharacterBody3D.new()
var cockpit: = Camera3D.new()
var chase: = Camera3D.new()
var smooth_chase: Camera3D
var smooth_chase_enabled := false
var chase_previous := Transform3D.IDENTITY
var chase_latest := Transform3D.IDENTITY
var chase_mode_button: Button
var display: CanvasLayer
var world_atlas: PanelContainer
var on_foot_map: Button
var atlas_mouse_mode := Input.MOUSE_MODE_VISIBLE
var message: Label
var metrics: Label
var action: Button
var view: Button
var throttle_pad: Button
var brake_pad: Button
var steer_pad: Button
var profile
var courier: = CONTRACT.new()
var service := SERVICE.new()
var scenic_park := ""
var shop_panel: CanvasLayer
var shop_street: Node3D
var furniture: Node3D
var parked_shop: = ""
var home_parked: = ""
var inside_home: = ""
var home_preview: = ""
var home: Node3D
var home_panel: CanvasLayer
var home_options_mode: = ""
var street_feed: = STREET_FEED.new()
var race_starts: Dictionary = {}
var inside_shop: = ""
var craft_pace: = Vector3.ONE
var trial: = TRIAL.new()
var interior: Node3D
var market_button: Button
var market_status: Label
var notice: = ""
var notice_time: = 0.0
var old_mouse: = Input.MOUSE_MODE_VISIBLE
var return_button: Button
var look_button: Button
var sidewalk_button: Button
var visibility_button: Button
var stream_button: Button
var shadow_button: Button
var near_shadow_range := false
var depot_button: Button
var feed_route_button: Button
var block_button: Button
var merge_blocks_requested := false
var route_reset_active := false
var route_reset_cover: ColorRect
var route_reset_status: Label
var feed_next_direction := 1
var feed_route_direction := 0
var feed_route_samples := PackedFloat32Array()
var feed_last_frame := -1
var feed_route_result := ""
var feed_route_over_33 := 0
var depot_next_direction := 1
var depot_last_frame := -1
var depot_inside := false
var depot_peak_ms := 0.0
var depot_approach_peak_ms := 0.0
var depot_over_33 := 0
var mood: Node3D
var daylight_study: = false
var dusk_on: = true
var neutral_env: Environment
var dusk_env: Environment
var frame_diagnostics: = FRAME_DIAGNOSTICS.new()
var frame_caption: = ""
var diagnostics_timer: = 0.0
var minimap: Control
var driving: = false
var near_craft: = false
var flight: = FLIGHT.new()
var gear := OFFTRAIL.new()
var offtrail_walk := false
var career = false
var career_markers: Array[Label3D] = []
var flight_lab: = false
var exotic_free_drive := false
var clean_free_drive := false
const BLOCK_BENCH := preload("res://scripts/world/block_benchmark.gd")
var auto_benchmark: Node
var auto_benchmark_throttle := false
var country_tour: = false
var river_tour: = false
var trinity_materials:=false
var west_hollow_fronts:=false
const SCENIC := {
	"sunbreak_coast": ["Sunbreak Coast Road",38,"Sunbreak Coast · Follow the beach road to the overlook"],
	"glasswater_lake": ["Glasswater Lake Road",24,"Glasswater Lake · See where the Trinity meets the coast"],
	"red_dune": ["Red Dune Scenic Loop",23,"Red Dune Country · Follow the scenic loop through the desert"],
	"westwood": ["Outer Metro Loop",244,"Westwood & Farms · Follow the west loop through forest and farmland"]
}
var scenic_id:=""

var lift_pad: Button
var lower_pad: Button
var lift_finger: = -1
var lower_finger: = -1
var craft_visual: Node3D
var flight_status: Label
var throttle_finger: = -1
var brake_finger: = -1
var steer_finger: = -1
var steer_start: = 0.0
var touch_steer: = 0.0
var speed: = 0.0
var display_timer: = 0.0
var garage_lights: Array[OmniLight3D] = []
var garage_lights_on: = true
var shop_transition: CanvasLayer
var entering_shop: = ""
var last_door_sample: = Vector3.ZERO


func _ready() -> void :
	for candidate in get_children():
		if candidate is OmniLight3D:
			garage_lights.append(candidate)
	var test_variant: = str(get_tree().get_meta("nfr_graphics_test", ""))
	career = test_variant == "career"
	flight_lab = test_variant == "flight_lab"
	# The historical flag gates the in-memory sandbox; tuning and benchmark
	# runs retain their Exotic loaner so comparisons are still like-for-like.
	exotic_free_drive = test_variant in ["free_drive_b2","free_drive_dunbar","free_drive_exotic","free_drive_tuning","block_benchmark"]
	clean_free_drive = test_variant in ["free_drive_b2","free_drive_dunbar","free_drive_exotic"]
	river_tour = test_variant == "river_tour"
	trinity_materials=test_variant=="trinity_materials"
	west_hollow_fronts=test_variant=="west_hollow_fronts"
	scenic_id=test_variant if SCENIC.has(test_variant) else ""
	country_tour = test_variant == "country_tour" or river_tour or trinity_materials or west_hollow_fronts or not scenic_id.is_empty()
	if test_variant.begins_with("home_"):
		var id: = test_variant.trim_prefix("home_")
		if HOME.HOMES.has(id): home_preview = id
	world = MAP.new()
	world.built_form_enabled = test_variant != "plain"
	world.name = "PracticeWorld"
	add_child(world)
	var test_path: = OS.get_environment("FOUNDRY_SAVE_PATH")
	if exotic_free_drive:
		profile = PROFILE.new("")
		var loaner := DUNBAR if test_variant == "free_drive_dunbar" else (B2_FREE_DRIVE_CRAFT if test_variant == "free_drive_b2" else EXOTIC_TEST_CRAFT)
		profile.craft = loaner
		profile.owns[loaner] = true
	elif career:
		profile = PROFILE.new("user://foundry_hollow_creek.cfg" if test_path.is_empty() else test_path)
		profile.career_enabled = true
	elif flight_lab:
		profile = PROFILE.new("user://flight_lab_never_written.cfg")
		profile.craft = "axiom_x4"
		profile.paint = "factory"
	elif country_tour:
		profile = PROFILE.new("user://asset_tour_never_written.cfg" if trinity_materials or west_hollow_fronts or not scenic_id.is_empty() else "user://country_tour_never_written.cfg")
		profile.craft = "axiom_x4" if river_tour or not scenic_id.is_empty() else "yardbird"
		profile.paint = "factory"
	elif not home_preview.is_empty():
		profile = PROFILE.new("user://housing_preview_%d.cfg" % Time.get_ticks_usec())
		profile.balance = 4000
	else:
		profile = PROFILE.new() if test_path.is_empty() else PROFILE.new(test_path)
	_make_craft()
	_make_display()
	shop_transition = SHOP_TRANSITION.new()
	add_child(shop_transition)
	shop_street = SHOP_WORLD.new()
	shop_street.name = "CityMarketDestinations"
	add_child(shop_street)
	furniture = DECOR.new()
	furniture.name = "PlayerDecor"
	add_child(furniture)
	furniture.update_placements(profile)
	shop_panel = SHOP.new()
	shop_panel.touch_mode = walk_controls.touch_mode
	add_child(shop_panel)
	shop_panel.closed.connect(_close_market)
	shop_panel.item_clicked.connect(_buy_market_item)
	shop_panel.showcase_requested.connect(_view_market_craft)
	shop_panel.delivery_clicked.connect(_begin_delivery)
	home_panel = HOME_PANEL.new()
	add_child(home_panel)
	home_panel.selected.connect(_home_selection)
	for id: String in HOME.RACES:
		race_starts[id] = HOME.route(id)[0]
	world_atlas.all_rows = WORLD_ATLAS.index(world.region.metro.destination_lanes,race_starts,world.region.metro.landmarks)
	var env: Environment = $Environment.environment.duplicate()
	var sky_material: = PanoramaSkyMaterial.new()
	sky_material.panorama = SKY_DAY
	var sky: = Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	sky.sky_material = sky_material
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.fog_enabled = true
	env.fog_light_color = Color("#a6a8bd")
	env.fog_density = 0.00115
	env.ambient_light_color = Color("#cbd4e2")
	neutral_env = env
	env.ambient_light_energy = 0.87
	dusk_env = neutral_env.duplicate()
	var sunset: = PanoramaSkyMaterial.new()
	sunset.panorama = SKY_DUSK
	var sky_evening: = Sky.new()
	sky_evening.radiance_size = Sky.RADIANCE_SIZE_64
	sky_evening.process_mode = Sky.PROCESS_MODE_QUALITY
	sky_evening.sky_material = sunset
	dusk_env.sky = sky_evening
	dusk_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	dusk_env.ambient_light_color = Color("#a5bce8")
	dusk_env.ambient_light_energy = 0.58
	dusk_env.fog_light_color = Color("#414869")
	dusk_env.fog_density = 0.00155
	dusk_env.fog_sky_affect = 0.36
	neutral_env.fog_sky_affect = 0.25
	mood = DUSK.new()
	mood.name = "DuskLook"
	add_child(mood)
	mood.configure(craft)
	daylight_study = test_variant != "v30"
	_set_look(false if daylight_study else true)
	if career:
		get_tree().remove_meta("nfr_graphics_test")
		_begin_career()
	elif flight_lab or country_tour or exotic_free_drive:
		get_tree().remove_meta("nfr_graphics_test")
		player.position = EXIT
		_interact()
		var spawn: = LAB_START
		var yaw: = PI
		if not scenic_id.is_empty():
			var scenic_row:=METRO.path(SCENIC[scenic_id][0],true)
			var index:int=SCENIC[scenic_id][1]
			spawn=scenic_row[index]
			var heading:=spawn.direction_to(scenic_row[index+1])
			yaw=atan2(-heading.x,-heading.y)
		elif trinity_materials:
			spawn=Vector2(1050.,2544.)
		elif west_hollow_fronts:
			var row:=METRO.path("West Hollow County Lane",true)
			spawn=row[45]
			var heading:=row[45].direction_to(row[46])
			yaw=atan2(-heading.x,-heading.y)
		elif river_tour:
			spawn = Vector2(-755, 2900)
			yaw = - PI * 0.5
		elif country_tour:
			var line: = METRO.path("Hollow Creek Lane", true)
			spawn = line[2]
			var forward: = line[2].direction_to(line[3])
			yaw = atan2( - forward.x, - forward.y)
		if exotic_free_drive and not clean_free_drive and get_tree().has_meta("nfr_depot_restart"):
			var lab: Dictionary = get_tree().get_meta("nfr_depot_restart")
			get_tree().remove_meta("nfr_depot_restart")
			var sign_: int = lab.direction
			var metro = world.region.metro
			if lab.get("route",false):
				spawn = Vector2(metro.DEPOT_X,metro.FEED_ROUTE_N if sign_ == 1 else metro.FEED_ROUTE_S)
				feed_route_direction = sign_
				feed_next_direction = -sign_
				feed_route_button.text = "Route: Face North" if feed_next_direction == 1 else "Route: Face South"
			else:
				spawn = Vector2(metro.DEPOT_X, metro.DEPOT_BOUNDARY - sign_ * 111.0)
				depot_next_direction = -sign_
			yaw = PI if sign_ == 1 else 0.0
			metro.set_depot_staged(lab.staged,lab.sliced,lab.get("baked",false))
			near_shadow_range = lab.near_shadow
			if lab.get("route",false) and lab.get("night",false): _set_look(true)
			_apply_shadow_range()
			metro.set_adaptive_detail(lab.adaptive, 0.0, false)
			if lab.adaptive: visibility_button.text = "Detail: Adaptive"
			_update_depot_stream_button()
			depot_button.text = "Depot: Face North" if depot_next_direction == 1 else "Depot: Face South"
		craft.position = Vector3(spawn.x, 0.65 + world.elevation(Vector3(spawn.x, 0, spawn.y)), spawn.y)
		craft.rotation.y = yaw
		world.update_streaming(craft.position, Vector3.ZERO)
		_make_chase_current()
		return_button.text = "Back to menu"
		if test_variant == "block_benchmark":
			auto_benchmark = BLOCK_BENCH.new()
			auto_benchmark.name = "BlockBenchmark"
			add_child(auto_benchmark)
			auto_benchmark.start(self)
	elif not home_preview.is_empty():
		get_tree().remove_meta("nfr_graphics_test")
		player.position = EXIT
		_interact()
		var d: Dictionary = HOME.HOMES[home_preview]
		var bay: Vector2 = d.bay
		var outside: Vector2 = d.road
		var p: = Vector3(bay.x, 0, bay.y)
		craft.position = p + Vector3.UP * (world.elevation(p) + 0.65)
		craft.rotation.y = atan2(bay.x - outside.x, bay.y - outside.y)
		world.update_streaming(craft.position, Vector3.ZERO)
		_make_chase_current()
		return_button.text = "Back to menu"
	elif get_tree().has_meta("nfr_graphics_test"):
		get_tree().remove_meta("nfr_graphics_test")
		var comparison: = GRAPHICS_TEST.new()
		comparison.name = "GraphicsTest"
		add_child(comparison)
		comparison.configure(self, daylight_study, world.built_form_enabled)

func _begin_career() -> void:
	var home_owned: bool = profile.homes.has("prairie_house")
	_place_career_craft()
	var start = FORGE_SITES.TRAILER if profile.salvage < 8 else Vector2(craft.position.x - 1.85, craft.position.z)
	if home_owned:
		home_parked = "prairie_house"
		start = HOME.HOMES.prairie_house.door + Vector2(-1.5, 0)
	world.update_streaming(Vector3(start.x, 0, start.y), Vector3.ZERO)
	_put_player_on_foot(_career_position(start, 1.0), -PI / 2)
	return_button.text = "Recover to home" if home_owned else "Recover to garage"
	for spec in FORGE_SITES.PARTS:
		_career_marker(spec[1], spec[0])
	_career_marker("Workbench", FORGE_SITES.BENCH)
	var house: Dictionary = HOME.HOMES.prairie_house
	_career_marker("FOR SALE   •   %d CR" % house.price, house.road + Vector2(3, 4))
	_update_career_markers()

func _career_position(at: Vector2, height: float) -> Vector3:
	var p = Vector3(at.x, 0, at.y)
	p.y = world.elevation(p) + height
	return p

func _place_career_craft() -> void:
	var owned: bool = profile.homes.has("prairie_house")
	if owned:
		craft.position = HOME_FRONT.spawn(world.region, "prairie_house", "bay", .65)
	else:
		craft.position = _career_position(FORGE_SITES.BAY, .36 if profile.salvage < 8 else .65)
	craft.rotation.y = PI / 2
	var ready: bool = profile.salvage >= 8
	if not ready:
		var previous: String = profile.craft
		profile.craft = "forge07"
		_apply_craft()
		profile.craft = previous
		craft_visual.rotation.z = .085
	else:
		craft_visual.rotation.z = 0.0

func _career_marker(caption: String, at: Vector2) -> void:
	var label = Label3D.new()
	label.text = caption
	label.font_size = 48
	label.outline_size = 6
	label.pixel_size = .008
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color("#ffcf84")
	label.position = _career_position(at, 1.75)
	add_child(label)
	career_markers.append(label)

func _update_career_markers() -> void:
	for i in FORGE_SITES.PARTS.size():
		career_markers[i].visible = profile.salvage < 8 and not (profile.salvage & (1 << i))
	career_markers[3].visible = profile.salvage == 7
	career_markers[4].visible = not profile.homes.has("prairie_house")

func _career_target() -> String:
	if driving or profile.salvage >= 8:
		return ""
	var at = Vector2(player.position.x, player.position.z)
	for i in FORGE_SITES.PARTS.size():
		if not (profile.salvage & (1 << i)) and at.distance_to(FORGE_SITES.PARTS[i][0]) < 2.65:
			return "salvage:%d" % i
	return "salvage:bench" if profile.salvage == 7 and at.distance_to(FORGE_SITES.BENCH) < 2.7 else ""

func _career_action(target: String) -> void:
	var key = target.get_slice(":", 1)
	if key == "bench":
		if profile.rebuild_prototype():
			_apply_craft()
			_place_career_craft()
			notice = "FORGE 07 is running. Your first sprint starts on West Colony Boulevard."
		else:
			notice = "Couldn’t save the rebuild. Try the workbench again."
	else:
		var index = key.to_int()
		notice = "%s recovered." % FORGE_SITES.PARTS[index][1] if profile.collect_salvage(index) else "Couldn’t save the part. Try again."
	notice_time = 4.0
	_update_career_markers()

func _career_objective() -> String:
	if profile.salvage == 7:
		return "Fit the lift system at the workshop bench."
	if profile.salvage < 8:
		var at = Vector2(player.position.x, player.position.z)
		if at.distance_to(FORGE_SITES.GARAGE) > 28:
			return "Follow Hollow Creek Lane, then turn left on West Colony Blvd to Salvage."
		return "FORGE surplus haul • Find the three reusable lift parts."
	if profile.homes.has("prairie_house"):
		return "FORGE engineering invite • Run the Prototype Benchmark at the proving grounds." if not profile.street_wins.has("forge_benchmark") else ""
	for id in HOME.CHAPTER_RACES:
		if not profile.street_wins.has(id):
			return "%d/3 district runs • Next: %s" % [profile.career_wins(), HOME.RACES[id].name]
	return "Hollow Creek deed • %d CR • Park in the house driveway" % HOME.HOMES.prairie_house.price

func _set_look(on: bool) -> void :
	dusk_on = on
	$Environment.environment = dusk_env if on else neutral_env
	$Sun.rotation_degrees = Vector3(-18, -51, 0) if on else Vector3(-26, -62, 0)
	$Sun.light_color = Color("#b6c7f8") if on else Color("#ffe2c0")
	$Sun.light_energy = 0.53 if on else 1.1
	_apply_shadow_range()
	world.set_realism(daylight_study and not on)
	if daylight_study and not on:
		$Sun.rotation_degrees = Vector3(-39, -23, 0)
		$Sun.light_color = Color("#fff1dd")
		$Sun.light_energy = 0.94
		neutral_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		neutral_env.ambient_light_color = Color("#dae2e9")
		neutral_env.ambient_light_energy = 0.63
		neutral_env.fog_light_color = Color("#b6c4ce")
		neutral_env.fog_density = 0.00085
		neutral_env.fog_sky_affect = 0.16
	world.set_dusk(on)
	mood.set_active(on)
	mood.set_craft_at(craft.position, craft.rotation.y, world.elevation(craft.position))
	look_button.text = "Look: Night" if on else ("Look: Daylight" if daylight_study else "Look: Original")
	_restart_frame_diagnostics()

func _toggle_look() -> void :
	if clean_free_drive: return
	_set_look( not dusk_on)

func _toggle_sidewalk() -> void :
	if clean_free_drive: return
	world.set_urban_visible( not world.urban_visible)
	sidewalk_button.text = "City Kit: On" if world.urban_visible else "City Kit: Off"
	_restart_frame_diagnostics()

func _toggle_detail_ranges() -> void:
	if clean_free_drive or not exotic_free_drive or not driving: return
	var metro = world.region.metro
	metro.set_adaptive_detail(not metro.adaptive_detail, craft.position.y - world.elevation(craft.position), flight.airborne)
	visibility_button.text = "Detail: Adaptive" if metro.adaptive_detail else "Detail: Stock"
	_restart_frame_diagnostics()

func _apply_shadow_range() -> void:
	# Off-camera casters can still shadow something visible. Let the renderer
	# select them, but limit its distant shadow coverage in this comparison.
	$Sun.directional_shadow_max_distance = 42.0 if near_shadow_range else (68.0 if dusk_on or daylight_study else 77.0)
	shadow_button.text = "Shadows: Near" if near_shadow_range else "Shadows: Stock"

func _toggle_shadow_range() -> void:
	if clean_free_drive or not exotic_free_drive or not driving: return
	near_shadow_range = not near_shadow_range
	_apply_shadow_range()
	_restart_frame_diagnostics()

func _update_depot_stream_button() -> void:
	var metro = world.region.metro
	stream_button.text = "Stream: Baked" if metro.feed_enabled else ("Stream: Sliced" if metro.depot_sliced else ("Stream: Staged" if metro.depot_staged else "Stream: Stock"))

func _toggle_depot_stream() -> void:
	if clean_free_drive or not exotic_free_drive or not driving: return
	var metro = world.region.metro
	if metro.feed_enabled:
		metro.set_depot_staged(false)
	elif metro.depot_sliced:
		metro.set_depot_staged(true,true,true)
	elif metro.depot_staged:
		metro.set_depot_staged(true,true)
	else:
		metro.set_depot_staged(true)
	_update_depot_stream_button()
	_restart_frame_diagnostics()

func _toggle_block_meshes() -> void:
	if clean_free_drive or not exotic_free_drive or not driving or route_reset_active: return
	merge_blocks_requested = not merge_blocks_requested
	block_button.text = "Blocks: Merged" if merge_blocks_requested else "Blocks: Original"
	notice = "Use Stream: Baked, then tap Route to apply"
	notice_time = 3.0

func _restart_at_depot() -> void:
	_restart_stream_route(false)

func _restart_stream_route(full_route: bool) -> void:
	if clean_free_drive or not exotic_free_drive or not driving or route_reset_active: return
	route_reset_active = true
	route_reset_cover.show()
	route_reset_status.text = "Preparing route…"
	_reposition_for_test.call_deferred(full_route)

func _reposition_for_test(full_route: bool) -> void:
	# Never reload Walkthrough from a touch or GUI signal. Keep the current
	# camera, world and loaner alive while the test window is rebuilt.
	var sign_ := feed_next_direction if full_route else depot_next_direction
	var metro: Node = world.region.metro
	var z: float = (metro.FEED_ROUTE_N if sign_ == 1 else metro.FEED_ROUTE_S) if full_route else metro.DEPOT_BOUNDARY-sign_*111.0
	await get_tree().process_frame
	await get_tree().process_frame
	throttle_finger = -1
	brake_finger = -1
	steer_finger = -1
	touch_steer = 0.0
	steer_start = 0.0
	_reset_flight()
	speed = 0.0
	craft.velocity = Vector3.ZERO
	metro.update_detail_altitude(0.0,false)
	await metro.clear_lab_tiles()
	metro.merge_block_meshes = full_route and merge_blocks_requested and metro.feed_enabled
	metro.seed_lab_feed = full_route and metro.feed_enabled
	var point := Vector3(metro.DEPOT_X,0,z)
	if is_instance_valid(auto_benchmark):
		var lap_start: Vector2 = auto_benchmark.lap_start()
		point = Vector3(lap_start.x,0,lap_start.y)
		metro.lab_pin_center = auto_benchmark.lap_center()
		metro.lab_pin_active = true
	craft.position = point + Vector3.UP*(world.elevation(point)+0.65)
	craft.rotation.y = PI if sign_ == 1 else 0.0
	craft.reset_physics_interpolation()
	_make_chase_current()
	route_reset_status.text = "Loading the test stretch…"
	for i in 64:
		world.update_streaming(craft.position,Vector3.ZERO)
		if metro.lab_window_ready(): break
		await get_tree().process_frame
	metro.seed_lab_feed = false
	# Let the physics server register the new colliders before accepting input.
	await get_tree().physics_frame
	feed_route_direction = sign_ if full_route and not is_instance_valid(auto_benchmark) else 0
	if full_route:
		feed_next_direction = -sign_
		feed_route_button.text = "Route: Face North" if feed_next_direction == 1 else "Route: Face South"
	else:
		depot_next_direction = -sign_
		depot_button.text = "Depot: Face North" if depot_next_direction == 1 else "Depot: Face South"
	_restart_frame_diagnostics()
	route_reset_cover.hide()
	route_reset_active = false

func _make_craft() -> void :
	craft.name = "StarterCraft"
	craft.position = PARK
	craft.rotation.y = PI
	craft.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	add_child(craft)
	var collision: = CollisionShape3D.new()
	collision.name = "CollisionShape3D"
	var hull: = BoxShape3D.new()
	hull.size = Vector3(1.36, 0.55, 2.6)
	collision.shape = hull
	craft.add_child(collision)
	_apply_craft()
	cockpit.far = 1900.0
	chase.far = 1900.0
	cockpit.fov = 78
	craft.add_child(cockpit)
	chase.position = Vector3(0, 2.1, 4.25)
	chase.rotation.x = - 0.27
	chase.fov = 75
	craft.add_child(chase)

func _apply_craft() -> void :
	var old: = craft.get_node_or_null("StarterCraftVisual")
	if old:
		craft.remove_child(old)
		old.queue_free()
	var pack: PackedScene = KITE if profile.craft == "kite" else STARTER_VISUAL
	var violet: bool = profile.craft == "violet"
	var forge: bool = profile.craft == "forge07"
	var ship_collision: = craft.get_node("CollisionShape3D") as CollisionShape3D
	var driver_hull: = ship_collision.shape as BoxShape3D
	driver_hull.size = FORGE_07.HULL if forge else (VIOLET.HULL if violet else Vector3(1.36, 0.55, 2.6))
	ship_collision.position = FORGE_07.HULL_CENTER if forge else Vector3(0, 0.105 if violet else 0.0, 0)

	cockpit.position = FORGE_07.COCKPIT_CAMERA if forge else (Vector3(0, 0.69, - 0.49) if violet else Vector3(0, 0.62, 0.12))
	var item: Dictionary = CATALOG.ITEMS[profile.craft]
	craft_pace = item.get("pace", Vector3.ONE)
	flight.equip(str(item.get("vehicle_class", "E")))
	var visual: Node3D
	if item.has("model"):
		visual = LIBRARY_CRAFT.make(profile.craft, false)
		if visual:
			driver_hull.size = visual.get_meta("hull")
			ship_collision.position = visual.get_meta("hull_center")
			cockpit.position = visual.get_meta("camera")
	if visual == null:
		visual = FORGE_07.make(false) if forge else (VIOLET.make(false) if violet else pack.instantiate() as Node3D)
	if not driving and Vector2(craft.position.x - PARK.x, craft.position.z - PARK.z).length() < 0.15:
		craft.position.y = 0.65 + _cradle_clearance(craft.position)
	visual.name = "StarterCraftVisual"
	visual.set_meta("owned_craft", profile.craft)
	craft.add_child(visual)
	craft_visual = visual
	gear.attach(visual,str(item.get("landing_rig","")))
	offtrail_walk = false
	_reset_view_lean()
	if is_instance_valid(lift_pad):
		_set_flight_ui()
	for leaf in visual.find_children("*", "MeshInstance3D", true, false):
		var mesh_node: = leaf as MeshInstance3D
		mesh_node.layers = 8
		if profile.factory_livery() or profile.paint == "factory":
			continue
		for i in mesh_node.mesh.get_surface_count():
			var mat: = mesh_node.mesh.surface_get_material(i) as StandardMaterial3D
			if mat and (mat.resource_name.begins_with("Burnt saffron") or mat.resource_name.begins_with("Paint |")):
				var revised: = mat.duplicate() as StandardMaterial3D
				revised.albedo_color = CATALOG.ITEMS[profile.paint].color
				revised.metallic = 0.54
				revised.roughness = 0.25
				mesh_node.set_surface_override_material(i, revised)

func _make_display() -> void :
	display = CanvasLayer.new()
	display.layer = 4
	add_child(display)
	flight_status = Label.new()
	flight_status.position = Vector2(25, 176)
	flight_status.add_theme_font_size_override("font_size", 17)
	flight_status.add_theme_color_override("font_color", Color("#c4dfdf"))
	display.add_child(flight_status)
	message = Label.new()
	message.position = Vector2(24, 75)
	message.add_theme_font_size_override("font_size", 20)
	display.add_child(message)
	metrics = Label.new()
	metrics.position = Vector2(24, 18)
	metrics.add_theme_font_size_override("font_size", 20)
	display.add_child(metrics)
	action = _button("Enter Cockpit", Vector2(2, -90), Vector2(182, 59))
	action.pressed.connect(_interact)
	view = _button("Camera", Vector2(2, 12), Vector2(132, 50))
	view.pressed.connect(_switch_camera)
	chase_mode_button = _button("Chase: Stock", Vector2(2,12), Vector2(184,50))
	chase_mode_button.offset_left -= 144
	chase_mode_button.offset_right -= 144
	chase_mode_button.pressed.connect(_toggle_smooth_chase)
	return_button = _button("Return to Garage", Vector2(2, 212), Vector2(218, 42))
	return_button.pressed.connect(_return_to_garage)
	look_button = _button("Look: Dusk", Vector2(0, 84), Vector2(172, 42))
	look_button.pressed.connect(_toggle_look)
	shadow_button = _button("Shadows: Stock", Vector2(0, 121), Vector2(175, 42))
	shadow_button.offset_left += 182
	shadow_button.offset_right += 182
	shadow_button.pressed.connect(_toggle_shadow_range)
	if exotic_free_drive and not clean_free_drive:
		look_button.offset_top = 121
		look_button.offset_bottom = 163
		message.position.y = 172
		flight_status.position.y = 200
	sidewalk_button = _button("City Kit: On", Vector2(2, 301), Vector2(190, 42))
	sidewalk_button.pressed.connect(_toggle_sidewalk)
	visibility_button = _button("Detail: Stock", Vector2(2, 301), Vector2(190, 42))
	visibility_button.offset_left -= 200
	visibility_button.offset_right -= 200
	visibility_button.pressed.connect(_toggle_detail_ranges)
	stream_button = _button("Stream: Stock", Vector2(2, 301), Vector2(190, 42))
	stream_button.offset_left -= 400
	stream_button.offset_right -= 400
	stream_button.pressed.connect(_toggle_depot_stream)
	depot_button = _button("Depot: Face North", Vector2(2, 301), Vector2(215, 42))
	depot_button.offset_left -= 600
	depot_button.offset_right -= 600
	depot_button.pressed.connect(_restart_at_depot)
	feed_route_button = _button("Route: Face North", Vector2(0, 254), Vector2(197, 42))
	feed_route_button.pressed.connect(_restart_stream_route.bind(true))
	block_button = _button("Blocks: Original", Vector2(0, 301), Vector2(197, 42))
	block_button.pressed.connect(_toggle_block_meshes)
	route_reset_cover = ColorRect.new()
	route_reset_cover.color = Color(0.025,0.035,0.055,0.94)
	route_reset_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	route_reset_cover.z_index = 100
	display.add_child(route_reset_cover)
	route_reset_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	route_reset_status = Label.new()
	route_reset_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	route_reset_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	route_reset_status.add_theme_font_size_override("font_size",29)
	route_reset_cover.add_child(route_reset_status)
	route_reset_status.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	route_reset_cover.hide()
	market_status = Label.new()
	market_status.position = Vector2(24, 228 if exotic_free_drive else 131)
	market_status.add_theme_font_size_override("font_size", 17)
	market_status.add_theme_color_override("font_color", Color("#f4ce9a"))
	display.add_child(market_status)
	market_button = _button("Decorate garage", Vector2(0, 162), Vector2(232, 48))
	market_button.pressed.connect(_market_action)
	minimap = MINIMAP.new()
	service.index(world.region.metro.destination_lanes)
	minimap.metro_destinations = world.region.metro.landmarks
	minimap.anchor_left = 1
	minimap.anchor_right = 1
	minimap.offset_left = -249
	minimap.offset_right = -25

	minimap.offset_top = 65
	minimap.offset_bottom = 245
	return_button.offset_top = 253
	return_button.offset_bottom = 294
	display.add_child(minimap)
	on_foot_map = _button("World map",Vector2(2,12),Vector2(132,50))
	on_foot_map.pressed.connect(_open_world_map)
	world_atlas = WORLD_ATLAS.new()
	world_atlas.name = "WorldMapPopup"
	world_atlas.z_index = 120
	display.add_child(world_atlas)
	world_atlas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	world_atlas.dismissed.connect(_close_world_map)
	world_atlas.waypoint_changed.connect(_set_world_waypoint)
	steer_pad = _button("Drag to steer", Vector2(0, -112), Vector2(180, 73))
	brake_pad = _button("Brake / Reverse", Vector2(2, -185), Vector2(182, 68))
	throttle_pad = _button("Throttle", Vector2(2, -271), Vector2(182, 72))
	lift_pad = _button("↑ Lift", Vector2(2, -271), Vector2(115, 72))
	lower_pad = _button("↓ Lower", Vector2(2, -185), Vector2(115, 68))
	for control in [lift_pad, lower_pad]:
		control.offset_left -= 200
		control.offset_right -= 200
	if walk_controls.touch_mode:

		on_foot_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
		action.mouse_filter = Control.MOUSE_FILTER_IGNORE
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chase_mode_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		look_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shadow_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sidewalk_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		visibility_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stream_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		depot_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		feed_route_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		block_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		market_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for pad in [steer_pad, brake_pad, throttle_pad, lift_pad, lower_pad]:
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_drive_ui(false)

func _button(title: String, offset: Vector2, dimensions: Vector2) -> Button:
	var button: = Button.new()
	button.text = title
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 21)
	display.add_child(button)
	var right: = offset.x > 0
	var bottom: = offset.y < 0
	button.anchor_left = float(right)
	button.anchor_right = float(right)
	button.anchor_top = float(bottom)
	button.anchor_bottom = float(bottom)
	button.offset_left = - dimensions.x - 24 if right else 24
	button.offset_top = offset.y
	button.offset_right = button.offset_left + dimensions.x
	button.offset_bottom = button.offset_top + dimensions.y
	return button

func is_board_button_at(point: Vector2) -> bool:
	if driving:
		return false
	return (is_instance_valid(action) and action.visible and action.get_global_rect().has_point(point)) or (
		is_instance_valid(market_button) and market_button.visible and market_button.get_global_rect().has_point(point)) or (
		is_instance_valid(on_foot_map) and on_foot_map.visible and on_foot_map.get_global_rect().has_point(point))

func _open_world_map() -> void:
	if get_tree().paused or route_reset_active or is_instance_valid(auto_benchmark): return
	if not entering_shop.is_empty() or not inside_shop.is_empty() or not inside_home.is_empty(): return
	if shop_panel.showing() or home_panel.showing(): return
	if trial.running or courier.running or not street_feed.id.is_empty():
		notice = "World map is available after the timed event."
		notice_time = 3.0
		return
	throttle_finger = -1
	brake_finger = -1
	steer_finger = -1
	lift_finger = -1
	lower_finger = -1
	touch_steer = 0.0
	if not driving: walk_controls._reset_center()
	frame_diagnostics.suspend()
	atlas_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	world_atlas.present(craft.position if driving else player.position,-craft.basis.z if driving else -player.basis.z)
	get_tree().paused = true

func _close_world_map() -> void:
	if not world_atlas.visible: return
	world_atlas.hide()
	Input.mouse_mode = atlas_mouse_mode
	get_tree().paused = false

func _set_world_waypoint(row: Dictionary) -> void:
	minimap.waypoint_active = not row.is_empty()
	minimap.waypoint_position = row.get("p",Vector2.ZERO)
	minimap.queue_redraw()

func _exit_tree() -> void:
	if is_instance_valid(world_atlas) and world_atlas.visible:
		get_tree().paused = false

func _input(event: InputEvent) -> void :
	if is_instance_valid(auto_benchmark):
		if auto_benchmark.consume(event): get_viewport().set_input_as_handled()
		return
	if route_reset_active:
		get_viewport().set_input_as_handled()
		return
	if not entering_shop.is_empty():
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(home_panel) and home_panel.showing():
		if home_panel.touch_event(event):
			get_viewport().set_input_as_handled()
		elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
			_close_home_panel()
			get_viewport().set_input_as_handled()
		return
	if is_instance_valid(shop_panel) and shop_panel.showing():
		if shop_panel.touch_event(event):
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
			_close_market()
			get_viewport().set_input_as_handled()
		return
	if not driving and walk_controls.touch_mode and event is InputEventScreenTouch and event.pressed and not event.canceled:
		if market_button.visible and market_button.get_global_rect().has_point(event.position):
			_market_action()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F:
			_market_action()
		if event.physical_keycode == KEY_E:
			_interact()
		if event.physical_keycode == KEY_C and driving:
			_switch_camera()
		if event.physical_keycode == KEY_U:
			_toggle_smooth_chase()
		if event.physical_keycode == KEY_G and driving:
			_toggle_look()
		if event.physical_keycode == KEY_H and exotic_free_drive and driving:
			_toggle_detail_ranges()
		if event.physical_keycode == KEY_J:
			_toggle_depot_stream()
		if event.physical_keycode == KEY_K:
			_restart_at_depot()
		if event.physical_keycode == KEY_Y:
			_toggle_shadow_range()
		if event.physical_keycode == KEY_M:
			_open_world_map()
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_R and driving:
			_return_to_garage()
	if not walk_controls.touch_mode and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and driving and minimap.visible and minimap.get_global_rect().has_point(event.position):
		_open_world_map()
		get_viewport().set_input_as_handled()
		return
	if not walk_controls.touch_mode or not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			if on_foot_map.visible and on_foot_map.get_global_rect().has_point(event.position):
				_open_world_map()
			elif action.visible and action.get_global_rect().has_point(event.position):
				_interact()
			elif chase_mode_button.visible and chase_mode_button.get_global_rect().has_point(event.position):
				_toggle_smooth_chase()
			elif driving and view.get_global_rect().has_point(event.position):
				_switch_camera()
			elif driving and return_button.visible and return_button.get_global_rect().has_point(event.position):
				_return_to_garage()
			elif driving and look_button.visible and look_button.get_global_rect().has_point(event.position):
				_toggle_look()
			elif shadow_button.visible and shadow_button.get_global_rect().has_point(event.position):
				_toggle_shadow_range()
			elif driving and sidewalk_button.visible and sidewalk_button.get_global_rect().has_point(event.position):
				_toggle_sidewalk()
			elif visibility_button.visible and visibility_button.get_global_rect().has_point(event.position):
				_toggle_detail_ranges()
			elif stream_button.visible and stream_button.get_global_rect().has_point(event.position):
				_toggle_depot_stream()
			elif depot_button.visible and depot_button.get_global_rect().has_point(event.position):
				_restart_at_depot()
			elif feed_route_button.visible and feed_route_button.get_global_rect().has_point(event.position):
				_restart_stream_route(true)
			elif block_button.visible and block_button.get_global_rect().has_point(event.position):
				_toggle_block_meshes()
			elif driving and market_button.visible and market_button.get_global_rect().has_point(event.position):
				_market_action()
			elif driving and minimap.visible and minimap.get_global_rect().has_point(event.position):
				_open_world_map()
			elif driving and lift_pad.visible and lift_finger == -1 and lift_pad.get_global_rect().has_point(event.position):
				lift_finger = event.index
			elif driving and lower_pad.visible and lower_finger == -1 and lower_pad.get_global_rect().has_point(event.position):
				lower_finger = event.index
			elif driving and throttle_finger == -1 and throttle_pad.get_global_rect().has_point(event.position):
				throttle_finger = event.index
			elif driving and brake_finger == -1 and brake_pad.get_global_rect().has_point(event.position):
				brake_finger = event.index
			elif driving and steer_finger == -1 and event.position.x < get_viewport().get_visible_rect().size.x * 0.5:
				steer_finger = event.index
				steer_start = event.position.x
			else:
				return
		else:
			if event.index == lift_finger:
				lift_finger = -1
			elif event.index == lower_finger:
				lower_finger = -1
			elif event.index == throttle_finger:
				throttle_finger = -1
			elif event.index == brake_finger:
				brake_finger = -1
			elif event.index == steer_finger:
				steer_finger = -1
				touch_steer = 0
			else:
				return
	elif driving and event.index == steer_finger:
		touch_steer = clampf((event.position.x - steer_start) / 62.0, -1, 1)
	else:
		return
	get_viewport().set_input_as_handled()

func _market_target() -> String:
	if flight_lab or country_tour or flight.airborne or not entering_shop.is_empty():
		return ""
	if career and profile.salvage < 8:
		return _career_target()
	if not inside_shop.is_empty() and interior:
		var feet: = player.position - interior.position
		var point: = Vector2(feet.x, feet.z)
		var exit_at: Vector3 = INTERIOR.EXIT
		if point.distance_to(Vector2(exit_at.x, exit_at.z)) < 1.52:
			return "exit"
		var desk: Vector3 = interior.counter_point
		if point.distance_to(Vector2(desk.x, desk.z)) < 1.52:
			return "counter:" + inside_shop
		return ""
	var housing: = _housing_target()
	if not housing.is_empty(): return housing
	if not inside_home.is_empty() or not home_parked.is_empty(): return ""
	if not driving:
		if not parked_shop.is_empty():
			return ""
		return "garage" if player.position.z > -6.7 and player.position.z < 7.1 and absf(player.position.x) < 5.15 else ""
	if courier.running or trial.running or not street_feed.id.is_empty() or absf(speed) > 2.6:
		return ""
	var pos: = Vector2(craft.position.x, craft.position.z)
	if not exotic_free_drive and not flight_lab and not country_tour:
		var service_target := service.target(pos,profile.craft)
		if not service_target.is_empty(): return service_target
		if service.carrying: return ""
	if pos.distance_to(REGION.START) < 19.0:
		return "redline"
	if pos.distance_to(CATALOG.PLACES.courier.position) < 15.0:
		return "courier"
	for id in SHOP_WORLD.SIDES:
		var bay: = SHOP_WORLD.parking_bay(id)
		if pos.distance_to(bay) < 3.15:
			return "park:" + id
	return ""

func _market_action() -> void :
	if not is_instance_valid(shop_panel) or shop_panel.showing():
		return
	var target: = _market_target()
	if target.is_empty():
		return
	if target.begins_with("salvage:"):
		_career_action(target)
		return
	if target.begins_with("service:"):
		notice = service.apply(target,Vector2(craft.position.x,craft.position.z),profile)
		notice_time = 6.0
		return
	if target.begins_with("home:"):
		_home_action(target)
		return
	if target == "redline":
		craft.position = Vector3(REGION.START.x, 0.65 + world.elevation(craft.position), REGION.START.y)
		craft.rotation.y = PI * 0.5
		craft.velocity = Vector3.ZERO
		speed = 0.0
		_reset_flight()
		trial.start()
		return
	if target.begins_with("park:"):
		_park_at_market(target.get_slice(":", 1))
		return
	if target == "exit":
		_exit_market()
		return
	if target.begins_with("counter:"):
		target = target.get_slice(":", 1)
	speed = 0.0
	craft.velocity = Vector3.ZERO
	throttle_finger = -1
	brake_finger = -1
	steer_finger = -1
	touch_steer = 0.0
	walk_controls.set_process_input(false)
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)
	old_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	display.hide()
	shop_panel.open_panel(target, profile)

func _park_at_market(id: String) -> void :
	var bay: = SHOP_WORLD.parking_bay(id)
	var side: float = SHOP_WORLD.SIDES[id]
	craft.position = Vector3(bay.x, 0.65, bay.y)
	craft.rotation.y = PI
	speed = 0.0
	craft.velocity = Vector3.ZERO
	parked_shop = id
	_reset_flight()
	_put_player_on_foot(Vector3(bay.x + side * 1.32, 0.91, bay.y - 0.36), - side * PI * 0.5)
	notice = "Parked. Walk through the lit doorway."
	notice_time = 4.0

func _standing_point(at: Vector3, ground: float) -> Vector3:
	var excludes: Array[RID] = [craft.get_rid(), player.get_rid()]
	var query := PhysicsRayQueryParameters3D.create(
		Vector3(at.x, ground + .42, at.z), Vector3(at.x, ground - .36, at.z),
		player.collision_mask, excludes)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit.normal.y >= cos(player.floor_max_angle):
		ground = hit.position.y
	return Vector3(at.x, ground + player.standing_offset(), at.z)

func _put_player_on_foot(at: Vector3, yaw: float) -> void :
	var leaving_craft := driving
	var outside_walk := offtrail_walk or not scenic_park.is_empty()
	player.outdoor_floor = Callable(world, "elevation") if outside_walk else Callable()
	# Off-trail already found and checked a standing point on one side.
	if leaving_craft and not offtrail_walk:
		at = _standing_point(at, at.y - .91)
	driving = false
	player.position = at
	last_door_sample = at
	player.rotation.y = yaw
	player.velocity = Vector3.ZERO
	player.set_standing_view()
	player.reset_physics_interpolation()
	var eye := player.get_node("Camera3D") as Camera3D
	eye.make_current()
	player.get_node("Capsule").set_deferred("disabled", false)
	player.set_physics_process(true)
	player.set_process_unhandled_input(true)
	walk_controls._reset_center()
	walk_controls.set_process_input(true)
	walk_controls.visible = walk_controls.touch_mode
	$Controls.visible = not walk_controls.touch_mode
	_set_drive_ui(false)

func _begin_shop_entry(id: String) -> void :
	if driving or parked_shop != id or not inside_shop.is_empty() or not entering_shop.is_empty():
		return
	entering_shop = id
	var place: Dictionary = CATALOG.PLACES[id]
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)
	walk_controls._reset_center()
	walk_controls.set_process_input(false)
	walk_controls.hide()
	$Controls.hide()
	display.hide()
	shop_transition.open(place.name, place.color)

	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.33).timeout
	_enter_market(id)
	walk_controls.set_process_input(false)

	await get_tree().process_frame
	shop_transition.hide()
	entering_shop = ""
	walk_controls.set_process_input(true)
	display.show()
	_refresh_market_hud()

func _enter_market(id: String) -> void :
	if driving or parked_shop != id or not inside_shop.is_empty():
		return
	interior = INTERIOR.new()
	add_child(interior)
	interior.build(id)
	inside_shop = id
	_sync_garage_lights()
	world.hide()
	shop_street.hide()
	$Garage.hide()
	craft.hide()
	mood.set_active(false)
	$Sun.hide()
	$Environment.environment = interior.camera_environment()
	_put_player_on_foot(interior.position + INTERIOR.SPAWN, 0.0)
	notice = ""
	notice_time = 0.0
	_refresh_market_hud()

func _exit_market() -> void :
	if inside_shop.is_empty() or interior == null:
		return
	var door: = SHOP_WORLD.front_door(inside_shop)
	var side: float = SHOP_WORLD.SIDES[inside_shop]
	var old: = interior
	interior = null
	inside_shop = ""
	remove_child(old)
	old.queue_free()
	world.show()
	shop_street.show()
	$Garage.show()
	craft.show()
	$Sun.show()
	$Environment.environment = dusk_env if dusk_on else neutral_env
	mood.set_active(dusk_on)
	_put_player_on_foot(Vector3(door.x - side * 0.88, 0.91, door.y), side * PI * 0.5)
	_refresh_market_hud()

func _close_market() -> void :
	if not shop_panel.showing():
		return
	shop_panel.shut()
	display.show()
	if not driving:
		walk_controls._reset_center()
		walk_controls.set_process_input(true)
		player.set_physics_process(true)
		player.set_process_unhandled_input(true)
	Input.mouse_mode = old_mouse
	_refresh_market_hud()

func _view_market_craft(id: String) -> void :
	if shop_panel.kind != "craft" or not shop_panel.showing() or inside_shop != "craft" or not is_instance_valid(interior):
		return
	if interior.showcase_model(id):
		_close_market()
		notice = CATALOG.ITEMS[id].name + " is on the Talon display pad."
		notice_time = 4.5

func _buy_market_item(id: String) -> void :
	var tab: String = shop_panel.kind
	var owned_garage_craft: bool = tab == "garage" and CATALOG.STOCK["craft"].has(id) and profile.is_owned(id)
	if not shop_panel.showing() or not (CATALOG.STOCK.get(tab, []).has(id) or owned_garage_craft):
		return
	var before_craft: String = profile.craft
	var before_paint: String = profile.paint
	var result: Dictionary = profile.use_item(id, tab != "garage")
	if result.ok:
		if before_craft != profile.craft or before_paint != profile.paint:
			_apply_craft()
		if CATALOG.ITEMS[id].kind == "decor":
			furniture.update_placements(profile)
		notice = result.message
		notice_time = 4.5
	shop_panel.refresh(result.message)

func _begin_delivery() -> void :
	if shop_panel.kind != "courier" or not driving:
		return
	if courier.start(Vector2(craft.position.x, craft.position.z)):
		notice = "Courier started. Follow the gold gate."
		notice_time = 4.0
		_close_market()

func _refresh_market_hud() -> void :
	var target: = _market_target()
	market_button.visible = not target.is_empty()
	if target.begins_with("salvage:"):
		var key = target.get_slice(":", 1)
		market_button.text = "Rebuild FORGE 07" if key == "bench" else "Salvage " + FORGE_SITES.PARTS[key.to_int()][1]
	elif target.begins_with("service:"):
		market_button.text = {
			"service:brief":"Parts haul • Utility craft",
			"service:start":"Load pump seals",
			"service:finish":"Unload • 260 CR",
			"service:cancel":"Return shipment"
		}.get(target,"Service job")
	elif target == "garage":
		market_button.text = "Garage & fleet"
	elif target == "redline":
		market_button.text = "Start Redline trial"
	elif target == "courier":
		market_button.text = "Start courier • 650 CR"
	elif target.begins_with("park:"):
		market_button.text = "Park & exit craft"
	elif target.begins_with("counter:"):
		market_button.text = "Browse at counter"
	elif target == "exit":
		market_button.text = "Exit to parking"
	elif target.begins_with("home:"):
		var verb: = target.get_slice(":", 1)
		market_button.text = {
			"park": "Park at property", "visit": "Visit property", "exit": "Exit to driveway", 
			"trophy": "Set shelf trophy", "feed": "Open race feed", "finish": "Home finishes", 
			"display": "Choose display craft", "race": "Post local sprint", "cancel": "Cancel street run"
		}.get(verb, "Property")
	if not driving and target.is_empty() and parked_shop.is_empty() and home_parked.is_empty() and inside_home.is_empty():
		market_status.text = ("%s" % notice if notice_time > 0.0 else _career_objective()) if career else ""
		return
	var line: = "%d CR" % profile.balance
	if courier.running:
		line += "   ·   Gate %d/4: %s   ·   %ds" % [courier.stage + 1, CATALOG.DELIVERY_NAMES[courier.stage], ceili(courier.remaining)]
	elif trial.running:
		line += "   ·   Redline %.1fs   ·   Gate %d/%d" % [trial.seconds, trial.stage + 1, trial.gates.size()]
	elif notice_time > 0.0:
		line += "   ·   " + notice
	elif service.carrying:
		line += "   ·   Pump seals aboard → Quarry Hills Scale"
	elif not street_feed.id.is_empty():
		line += "   ·   " + street_feed.text()
	elif target == "redline" and profile.redline_best > 0.0:
		line += "   ·   Redline best %.2fs" % profile.redline_best
	elif driving and target.is_empty():
		var p: = Vector2(craft.position.x, craft.position.z)
		for id in CATALOG.PLACES:
			if p.distance_to(CATALOG.PLACES[id].position) < 30.0:
				line += "   ·   " + ("Slow down to start Ion Courier" if id == "courier"
					else "Pull into the gold bay: " + CATALOG.PLACES[id].name)
				break
	if career and notice_time <= 0.0 and not courier.running and not trial.running and not service.carrying and street_feed.id.is_empty():
		var objective = _career_objective()
		if not objective.is_empty():
			line += "   ·   " + objective
	market_status.text = line

func _cradle_clearance(p: Vector3) -> float:
	var distance: = Vector2(p.x - PARK.x, p.z - PARK.z).length()
	if distance >= 5.2:
		return 0.0
	var coll: = craft.get_node("CollisionShape3D") as CollisionShape3D
	var box: = coll.shape as BoxShape3D
	var bottom: = 0.65 + coll.position.y - box.size.y * 0.5

	return maxf(0.0, 0.374 - bottom) * (1.0 - smoothstep(2.6, 5.2, distance))

func _move_hover_height(delta: float, regional: bool) -> void :
	var p: = craft.position
	var center: float = world.elevation(p)
	var ride: float = 0.65 + center + _cradle_clearance(p) + flight.ride_offset(speed)
	var rate: = 20.0 if regional else 9.0
	if absf(p.x - CITY_PLAN.SKYWAY_X) < 8.9 and p.z > CITY_PLAN.SKYWAY_Z[0] - 4.0 and p.z < CITY_PLAN.SKYWAY_Z[-1] + 4.0:
		var collision: = craft.get_node("CollisionShape3D") as CollisionShape3D
		var hull: = collision.shape as BoxShape3D
		var extent: float = (absf(craft.basis.z.z) * hull.size.z + absf(craft.basis.x.z) * hull.size.x) * 0.5


		var sweep: float = - craft.basis.z.z * speed * delta
		var lower: = p.z - extent + minf(0.0, sweep)
		var upper: = p.z + extent + maxf(0.0, sweep)
		var deck: = maxf(center, maxf(CITY_PLAN.elevation(Vector2(p.x, lower)), 
			CITY_PLAN.elevation(Vector2(p.x, upper))))
		var bottom: float = collision.position.y - hull.size.y * 0.5
		var minimum: = deck - bottom + 0.047
		var target: = maxf(ride, minimum + 0.03)
		craft.position.y = maxf(minimum, move_toward(p.y, target, 20.0 * delta))
		return
	craft.position.y = move_toward(p.y, ride, rate * delta)

func _offtrail_surface(ground: float, hover_y: float) -> float:
	# Only sampled once at the end of approach, never in normal driving/flight.
	var heights := PackedFloat32Array()
	var highest := -INF
	var excludes: Array[RID] = [craft.get_rid(),player.get_rid()]
	for offset: Vector2 in craft_visual.get_meta("landing_samples", OFFTRAIL.CORNERS):
		var p: Vector3 = craft.position + craft.basis * Vector3(offset.x,0,offset.y)
		var g: float = world.elevation(p)
		if g < -.34 and METRO.water(Vector2(p.x,p.z)): return INF
		var query := PhysicsRayQueryParameters3D.create(Vector3(p.x,hover_y+1.35,p.z),Vector3(p.x,g-.26,p.z),1,excludes)
		query.hit_from_inside = true
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty() and (hit.position.y > g+.21 or hit.normal.length_squared() < .5): return INF
		heights.append(g)
		highest = maxf(highest,g)
	if not OFFTRAIL.terrain_ok(heights): return INF
	# Fitted road-base is also the deployed foot plane, both assets authored floor-zero.
	return maxf(highest,ground) - LIBRARY_CRAFT.ROAD_BASE + OFFTRAIL.SOLE_CLEARANCE

func _offtrail_exit() -> Vector3:
	for sign_x: float in [-1.0,1.0]:
		var p: Vector3 = craft.position + craft.basis.x*sign_x*1.85
		var g: float = world.elevation(p)
		if absf(g-world.elevation(craft.position)) > .45 or (g < -.34 and METRO.water(Vector2(p.x,p.z))):
			continue
		var excludes: Array[RID] = [craft.get_rid(),player.get_rid()]
		var from := Vector3(craft.position.x,g+.94,craft.position.z)
		var to := Vector3(p.x,g+.94,p.z)
		var query := PhysicsRayQueryParameters3D.create(from,to,1,excludes)
		query.hit_from_inside = true
		var space := get_world_3d().direct_space_state
		if not space.intersect_ray(query).is_empty(): continue
		var standing := _standing_point(p, g)
		var capsule := player.get_node("Capsule") as CollisionShape3D
		var clearance := PhysicsShapeQueryParameters3D.new()
		clearance.shape = capsule.shape
		clearance.transform = Transform3D(Basis.IDENTITY, standing + capsule.position)
		clearance.collision_mask = player.collision_mask
		clearance.exclude = excludes
		if not space.intersect_shape(clearance, 1).is_empty(): continue
		return standing
	return Vector3.INF

func _scenic_parking() -> String:
	if flight_lab or country_tour or flight.airborne or flight.landing or absf(speed)>=1.05:
		return ""
	if trial.running or courier.running or not street_feed.id.is_empty():
		return ""
	return service.nearby(Vector2(craft.position.x,craft.position.z))

func _can_park() -> bool:
	if gear.state == OFFTRAIL.LANDED: return true
	if not _scenic_parking().is_empty(): return true
	if career:
		var p = Vector2(craft.position.x, craft.position.z)
		return not flight.airborne and absf(speed) < 1.05 and p.distance_to(FORGE_SITES.BAY) < 3.2
	return not flight_lab and not country_tour and not flight.airborne and Vector2(craft.position.x - PARK.x, craft.position.z - PARK.z).length() < 2.65 and absf(speed) < 1.05

func _interact() -> void :
	if career and profile.salvage < 8:
		return
	if driving and gear.state == OFFTRAIL.LANDED:
		var side := _offtrail_exit()
		if side == Vector3.INF:
			gear.refusal = "No safe space beside the craft"
			gear.refusal_time = 3.0
			return
		offtrail_walk = true
		_put_player_on_foot(side,craft.rotation.y)
		return
	var pullout := _scenic_parking() if driving else ""
	if not pullout.is_empty():
		var bay: Dictionary = service.bays[pullout]
		var at: Vector2 = bay.at
		var side: Vector2 = bay.side
		var walk := at + side*2.06
		var inward := Vector2(side.y,-side.x)
		scenic_park = pullout
		_reset_flight()
		speed = 0.0
		craft.velocity = Vector3.ZERO
		craft.position = _career_position(at,.65)
		craft.rotation.y = atan2(-inward.x,-inward.y)
		_put_player_on_foot(_career_position(walk,.95),atan2(-inward.x,-inward.y))
		return
	if career and driving and _can_park():
		_reset_flight()
		speed = 0.0
		craft.velocity = Vector3.ZERO
		craft.position = _career_position(FORGE_SITES.BAY, .65)
		craft.rotation.y = PI / 2
		_put_player_on_foot(_career_position(FORGE_SITES.BAY + Vector2(-1.85, 0), .95), -PI / 2)
		return
	if not driving and inside_shop.is_empty() and inside_home.is_empty() and not home_panel.showing() and player.position.distance_to(craft.position) < 2.65:
		parked_shop = ""
		home_parked = ""
		scenic_park = ""
		if not offtrail_walk: _reset_flight()
		offtrail_walk = false
		driving = true
		player.outdoor_floor = Callable()
		player.set_physics_process(false)
		player.set_process_unhandled_input(false)
		player.get_node("Capsule").set_deferred("disabled", true)
		walk_controls.set_process_input(false)
		walk_controls.hide()
		$Controls.hide()
		if profile.factory_livery():
			_make_chase_current()
		else:
			cockpit.make_current()
		_set_drive_ui(true)
	elif driving and _can_park():
		_reset_flight()
		speed = 0.0
		craft.velocity = Vector3.ZERO
		craft.position = PARK
		craft.position.y += _cradle_clearance(PARK)
		craft.rotation.y = PI
		_put_player_on_foot(EXIT, -.45)

func _switch_camera() -> void :
	if cockpit.current:
		_make_chase_current()
	else:
		cockpit.make_current()

func _toggle_smooth_chase() -> void:
	if clean_free_drive or not exotic_free_drive or not driving or route_reset_active or is_instance_valid(auto_benchmark): return
	smooth_chase_enabled = not smooth_chase_enabled
	chase_mode_button.text = "Chase: Smooth" if smooth_chase_enabled else "Chase: Stock"
	_make_chase_current()
	_restart_frame_diagnostics()

func _make_chase_current() -> void:
	if not smooth_chase_enabled:
		chase.make_current()
		return
	if not is_instance_valid(smooth_chase):
		smooth_chase = Camera3D.new()
		smooth_chase.name = "InterpolatedChase"
		smooth_chase.top_level = true
		smooth_chase.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		smooth_chase.fov = chase.fov
		smooth_chase.near = chase.near
		smooth_chase.far = chase.far
		smooth_chase.keep_aspect = chase.keep_aspect
		smooth_chase.cull_mask = chase.cull_mask
		add_child(smooth_chase)
	# Snap deliberately on camera switches and route resets, never lerp
	# across a reposition. The raw chase remains attached to the craft.
	_reset_chase_samples(chase.global_transform)
	smooth_chase.global_transform = chase_latest
	smooth_chase.make_current()

func _reset_chase_samples(pose: Transform3D) -> void:
	chase_previous = pose
	chase_latest = pose

func _push_chase_pose(pose: Transform3D) -> void:
	# Shop/garage placement and other teleports must not sweep the camera.
	if pose.origin.distance_squared_to(chase_latest.origin) > 64.0:
		_reset_chase_samples(pose)
	else:
		chase_previous = chase_latest
		chase_latest = pose

func _render_chase(frac: float) -> void:
	if smooth_chase_enabled and is_instance_valid(smooth_chase) and smooth_chase.current:
		smooth_chase.global_transform = chase_previous.interpolate_with(chase_latest,clampf(frac,0.0,1.0))

func _reset_view_lean() -> void :
	if is_instance_valid(craft_visual):
		craft_visual.rotation.x = 0.0
		craft_visual.rotation.z = 0.0
	cockpit.rotation.x = 0.0
	cockpit.rotation.z = 0.0
	chase.rotation.x = - 0.27
	chase.rotation.z = 0.0

func _reset_flight() -> void :
	flight.reset()
	gear.reset()
	offtrail_walk = false
	lift_finger = -1
	lower_finger = -1
	_reset_view_lean()

func _set_flight_ui() -> void :
	var show_pads: bool = driving and walk_controls.touch_mode and not courier.running and not trial.running
	var can_fly := flight.ceiling > 0.0
	lift_pad.visible = show_pads and (can_fly or (gear.ready and gear.state >= OFFTRAIL.SETTLE))
	lift_pad.text = "↑ Lift" if can_fly else "↑ Hover"
	lower_pad.visible = show_pads and (can_fly or gear.ready)
	lower_pad.text = "↓ Land" if gear.ready else "↓ Lower"
	flight_status.visible = driving

func _set_drive_ui(enabled: bool) -> void :
	lift_finger = -1
	lower_finger = -1
	throttle_finger = -1
	brake_finger = -1
	steer_finger = -1
	touch_steer = 0.0
	for button in [view, steer_pad, brake_pad, throttle_pad]:
		button.visible = enabled
	chase_mode_button.visible = enabled and exotic_free_drive and not clean_free_drive
	action.text = "Park & Exit" if enabled else "Enter Cockpit"
	action.offset_top = -90 if enabled or not walk_controls.touch_mode else -168
	action.offset_bottom = action.offset_top + 59
	action.visible = not enabled and player.position.distance_to(craft.position) < 2.65
	metrics.visible = enabled
	_set_flight_ui()
	minimap.visible = enabled
	on_foot_map.visible = not enabled and inside_shop.is_empty() and inside_home.is_empty()
	return_button.visible = enabled
	look_button.visible = enabled and not clean_free_drive
	sidewalk_button.visible = enabled and not clean_free_drive
	visibility_button.visible = enabled and exotic_free_drive and not clean_free_drive
	shadow_button.visible = enabled and exotic_free_drive and not clean_free_drive
	stream_button.visible = enabled and exotic_free_drive and not clean_free_drive
	depot_button.visible = enabled and exotic_free_drive and not clean_free_drive
	feed_route_button.visible = enabled and exotic_free_drive and not clean_free_drive
	block_button.visible = enabled and exotic_free_drive and not clean_free_drive
	if not enabled:
		message.text = ""

func _return_to_garage() -> void :
	if not driving:
		return
	if flight_lab or country_tour or exotic_free_drive or not home_preview.is_empty():
		get_tree().change_scene_to_file(FRONT_MENU)
		return
	if trial.running:
		trial.abort()
	if service.carrying:
		service.carrying = false
		notice = "Parts haul canceled on garage return."
		notice_time = 4.0
	street_feed.clear()
	_reset_flight()

	if courier.running:
		courier.abort()
		notice = "Delivery canceled on garage return."
		notice_time = 4.0
	if career:
		_place_career_craft()
		world.update_streaming(craft.position, Vector3.ZERO)
	else:
		craft.position = PARK
		craft.position.y += _cradle_clearance(PARK)
		craft.rotation.y = PI
	craft.velocity = Vector3.ZERO
	speed = 0.0
	throttle_finger = -1
	brake_finger = -1
	steer_finger = -1
	touch_steer = 0.0
	action.visible = true

func _notification(what: int) -> void :
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		lift_finger = -1
		lower_finger = -1
		throttle_finger = -1
		brake_finger = -1
		steer_finger = -1
		touch_steer = 0.0

func _sync_garage_lights() -> void :
	var at: Vector3 = craft.position if driving else player.position
	var radius: float = 25.0 if garage_lights_on else 22.0
	var enabled: bool = inside_shop.is_empty() and inside_home.is_empty() and Vector2(at.x, at.z).length_squared() < radius * radius
	if garage_lights_on != enabled:
		garage_lights_on = enabled
		for bulb in garage_lights:
			bulb.visible = enabled

func _physics_process(delta: float) -> void :
	if route_reset_active or (is_instance_valid(auto_benchmark) and not auto_benchmark_throttle): return
	_sync_garage_lights()
	if not entering_shop.is_empty() or shop_panel.showing() or home_panel.showing():
		return
	if not driving:
		if not inside_home.is_empty():
			action.hide()
			message.text = "Walk to the race feed, trophy shelf or finishes cabinet"
			return
		near_craft = (not career or profile.salvage >= 8) and inside_shop.is_empty() and player.position.distance_to(craft.position) < 2.65
		action.visible = near_craft
		if not inside_shop.is_empty():
			message.text = "Walk to the lit counter to shop"
			return
		var at: Vector3 = player.position
		var previous: = last_door_sample
		last_door_sample = at
		if not parked_shop.is_empty() and SHOP_WORLD.crossed_door(parked_shop, previous, at):
			_begin_shop_entry(parked_shop)
			return
		message.text = "" if near_craft else ("Walk to the front door or go back to your craft" if not home_parked.is_empty() else ("Walk through the lit doorway to enter" if not parked_shop.is_empty() else "Approach the craft to board"))
		if not scenic_park.is_empty():
			message.text = scenic_park + (" · Parked" if near_craft else " · Return to your craft to board")
		if career and profile.salvage < 8:
			message.text = ""
		world.update_streaming(player.position, Vector3.ZERO)
		return

	var throttle: = throttle_finger >= 0 or Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
	var brake: = brake_finger >= 0 or Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
	var steer: = touch_steer + float(Input.is_physical_key_pressed(KEY_D)) + float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A)) - float(Input.is_physical_key_pressed(KEY_LEFT))
	var point: = Vector2(craft.position.x, craft.position.z)
	var regional: = REGION.outside(point)
	var ground: float = world.elevation(craft.position)
	var flight_locked: bool = trial.running or courier.running or not street_feed.id.is_empty() or (craft.position.z < 22.0 and absf(craft.position.x) < 17.0)
	var lift: = lift_finger >= 0 or Input.is_physical_key_pressed(KEY_Q)
	var lower: = lower_finger >= 0 or Input.is_physical_key_pressed(KEY_Z)
	var auto_pace := INF
	if is_instance_valid(auto_benchmark):
		var command: Vector2 = auto_benchmark.drive_control(craft.position,-craft.basis.z,speed)
		throttle = auto_benchmark_throttle
		brake = false
		steer = command.x
		auto_pace = command.y
		lift = false
		lower = false
	var floor_y: float = ground + 0.65 + _cradle_clearance(craft.position)
	var vy: float
	if gear.ready:
		var tapped := lower and not gear.held
		gear.held = lower
		if gear.state != OFFTRAIL.NONE and (lift or throttle or flight_locked):
			if gear.state >= OFFTRAIL.SETTLE: flight.reset()
			gear.state = OFFTRAIL.NONE
		if tapped and not lift and not throttle and not flight_locked and gear.state == OFFTRAIL.NONE:
			if ground < -.34 and METRO.water(point):
				gear.reject("Landing refused · water below")
			else:
				gear.state = OFFTRAIL.APPROACH
				gear.refusal_time = 0.0
		gear.tick_visual(delta)
		if gear.state == OFFTRAIL.APPROACH and absf(speed) < OFFTRAIL.REJECT_SPEED and craft.position.y <= floor_y + .25:
			var seat := _offtrail_surface(ground, floor_y)
			if is_inf(seat):
				gear.reject("Landing refused · find dry, level ground")
			else:
				gear.seat_y = seat
				gear.state = OFFTRAIL.SETTLE
				flight.airborne = true
		if gear.state == OFFTRAIL.SETTLE:
			# Extend the gear at hover height before the final contact descent.
			if gear.down >= .999:
				vy = clampf((gear.seat_y-craft.position.y)*5.0,-.52,.33)
				if absf(gear.seat_y-craft.position.y) < .024:
					gear.state = OFFTRAIL.LANDED
					flight.reset()
					vy = 0.0
		elif gear.state == OFFTRAIL.NONE and not tapped and not flight.airborne:
			vy = flight.step(craft.position.y,ground,floor_y,lift,false,flight_locked,delta)
		elif gear.state < OFFTRAIL.SETTLE:
			vy = flight.step(craft.position.y,ground,floor_y,lift,gear.state == OFFTRAIL.APPROACH,flight_locked,delta)
	else:
		vy = flight.step(craft.position.y,ground,floor_y,lift,lower,flight_locked,delta)
	var prior_speed: = speed
	var speed_limit: float = 10.0 if craft.position.z < 17 and absf(craft.position.x) < 10 else TOP_SPEED * profile.speed_factor() * craft_pace.x
	if regional and not flight.airborne and not world.region.on_road(point, 2.0):
		speed_limit = minf(speed_limit, 16.0)
	speed_limit = minf(speed_limit,auto_pace)
	if gear.state != OFFTRAIL.NONE:
		speed = move_toward(speed,0.0,13.0*delta) if gear.state == OFFTRAIL.APPROACH else 0.0
	elif brake:
		speed = move_toward(speed, -7.0, (28.0 if speed > 0.0 else 6.5) * delta)
	elif throttle:
		speed = move_toward(speed, speed_limit, 11.0 * profile.acceleration_factor() * craft_pace.y * delta)
	else:
		speed = move_toward(speed, 0.0, (1.8 if flight.airborne else 4.3) * delta)
	if speed > speed_limit:
		speed = move_toward(speed, speed_limit, 18.0 * delta)
	var lean: = flight.tilt(clampf(steer, -1, 1), speed, (speed - prior_speed) / delta, delta)
	if absf(speed) > 0.22:
		var steer_power: = flight.smoothed_steer if flight.airborne else clampf(steer, -1, 1)
		var air_turn: = lerpf(0.63, 1.04, smoothstep(4.0, 27.0, absf(speed))) if flight.airborne else 1.0
		craft.rotate_y( - steer_power * clampf(absf(speed) * 0.22, 0.16, 1.48) * profile.steering_factor() * craft_pace.z * signf(speed) * air_turn * delta)
	if not flight.airborne and gear.state < OFFTRAIL.SETTLE:
		_move_hover_height(delta, regional)
	var travel: = - craft.basis.z * speed
	var last: = Vector3(craft.velocity.x, 0.0, craft.velocity.z)
	if flight.airborne:

		travel = last.lerp(travel, 1.0 - exp(-5.25 * delta))
	elif absf(flight.smoothed_steer) > 0.035 and absf(speed) > 3.0 and last.length_squared() > 1.0:


		var prior_direction: = last.normalized()
		var intended: = travel.normalized()
		if prior_direction.dot(intended) > 0.65:
			travel = prior_direction.lerp(intended, 1.0 - exp(-14.0 * delta)).normalized() * absf(speed)
	if gear.state >= OFFTRAIL.SETTLE: travel = Vector3.ZERO
	craft.velocity = Vector3(travel.x, vy if flight.airborne else 0.0, travel.z)
	if craft.move_and_slide():
		var wall: = false
		for i in craft.get_slide_collision_count():
			var normal: = craft.get_slide_collision(i).get_normal()
			if gear.state in [OFFTRAIL.APPROACH,OFFTRAIL.SETTLE] and vy < -.05 and (normal.y > .45 or absf(normal.y) < .35):
				gear.reject("Landing blocked · move clear of the obstacle")
				flight.vertical_speed = 0.0
				flight.target_y = maxf(craft.position.y,floor_y)
			elif flight.airborne:
				flight.impact(normal, craft.position.y)
			if absf(normal.y) < 0.55:
				wall = true
		if wall or not flight.airborne:
			speed *= - 0.17
			craft.velocity.x = 0.0
			craft.velocity.z = 0.0
	if is_instance_valid(craft_visual):
		craft_visual.rotation.x = lean.x
		craft_visual.rotation.z = lean.y
	chase.rotation.x = - 0.27 + lean.x * 0.31
	chase.rotation.z = lean.y * 0.25
	cockpit.rotation.x = lean.x * 0.58
	cockpit.rotation.z = lean.y * 0.59
	if regional or flight.airborne:
		var before: = craft.position
		craft.position.z = clampf(craft.position.z, 155.0 if craft.position.x < -555.0 else 10.7, METRO.NORTH)
		craft.position.x = clampf(craft.position.x, METRO.WEST, METRO.EAST if craft.position.z >= 1125.0 else 550.0)
		if craft.position != before:
			speed *= - 0.17
	var drive_point: = Vector2(craft.position.x, craft.position.z)
	var info: = trial.tick(drive_point, delta, profile) if trial.running else courier.tick(drive_point, delta, profile)
	if not trial.running and not courier.running and not flight.airborne:
		var race_result: = street_feed.tick(drive_point, delta, profile)
		if not race_result.is_empty(): info = race_result
	if not info.is_empty():
		notice = info
		notice_time = 5.0
	var next_gate: = _active_gate()
	shop_street.set_gate(next_gate, next_gate != Vector2.ZERO, world.elevation(Vector3(next_gate.x, 0, next_gate.y)))
	world.street_life.courier_lane = courier.running
	if smooth_chase_enabled and is_instance_valid(smooth_chase):
		_push_chase_pose(chase.global_transform)
	world.update_streaming(craft.position, Vector3(craft.velocity.x, 0.0, craft.velocity.z))
	_set_flight_ui()
	action.visible = _can_park()
	action.text = "Exit Craft" if gear.state == OFFTRAIL.LANDED else "Park & Exit"
	if exotic_free_drive and not action.visible and not flight_locked:
		var listing: Dictionary = CATALOG.ITEMS[profile.craft]
		message.text = "Free Drive · %s · Class %s" % [listing.name,listing.get("vehicle_class","E")]
	elif flight_lab:
		message.text = "Flight Lab · Axiom X4 loaner" if flight.airborne else ("Hold Lift to take off · release to hold altitude" if walk_controls.touch_mode else "Hold Q to take off · release to hold altitude")
	elif river_tour:
		message.text = "River Tour · Axiom X4 loaner · Lift for a view of both banks"
	elif not scenic_id.is_empty():
		message.text=SCENIC[scenic_id][2]
	elif trinity_materials:
		message.text="Trinity Materials · Follow Arts Avenue to the new shopfronts"
	elif west_hollow_fronts:
		message.text="West Hollow Roadfronts · Turn into a gravel driveway"
	elif country_tour:
		message.text = "Country Tour · Hollow Creek (HC) / Elm Bend (EB)"
	elif flight_locked and lift and flight.ceiling > 0.0:
		message.text = "Lift locked here · leave the garage or finish the ground event"
	elif action.visible:
		var stop := _scenic_parking()
		message.text = "Free Drive · explore any road" if stop.is_empty() else stop + " · Park & explore"
	elif craft.position.z < 17.0:
		message.text = "Exit the garage and choose your route"
	else:
		message.text = ""

func _restart_frame_diagnostics() -> void :
	frame_diagnostics.reset()
	frame_caption = ""
	diagnostics_timer = 0.0
	depot_last_frame = -1
	depot_inside = false
	depot_peak_ms = 0.0
	depot_approach_peak_ms = 0.0
	depot_over_33 = 0
	feed_route_samples.clear()
	feed_last_frame = -1
	feed_route_result = ""
	feed_route_over_33 = 0

func _sample_feed_route(now: int) -> void:
	if feed_route_direction == 0 or not feed_route_result.is_empty(): return
	if feed_route_samples.is_empty() and absf(speed) < 3.0:
		feed_last_frame = -1
		return
	if feed_last_frame >= 0 and feed_route_samples.size()<16000:
		var ms := float(now-feed_last_frame)/1000.0
		feed_route_samples.append(ms)
		feed_route_over_33 += int(ms>=33.0)
	feed_last_frame = now
	var metro = world.region.metro
	if (feed_route_direction == 1 and craft.position.z >= metro.FEED_ROUTE_S) or (feed_route_direction == -1 and craft.position.z <= metro.FEED_ROUTE_N):
		if feed_route_samples.size() < 20: return
		feed_route_samples.sort()
		var p99 := feed_route_samples[mini(ceili(feed_route_samples.size()*0.99)-1,feed_route_samples.size()-1)]
		feed_route_result = "Route p99 %.1f ms · %d ≥33 ms · %d merged" % [p99,feed_route_over_33,metro.mounted_block_pages]

func _process(delta: float) -> void :
	if route_reset_active: return
	if not entering_shop.is_empty() or shop_panel.showing() or home_panel.showing():
		frame_diagnostics.suspend()
		return
	on_foot_map.visible = not driving and inside_shop.is_empty() and inside_home.is_empty()
	notice_time = maxf(0.0, notice_time - delta)
	_refresh_market_hud()
	if not driving:
		frame_diagnostics.suspend()
		return
	if smooth_chase_enabled:
		_render_chase(Engine.get_physics_interpolation_fraction())
	var ground_y: float = world.elevation(craft.position)
	var agl := maxf(0.0, craft.position.y - ground_y)
	mood.set_craft_at(craft.position, craft.rotation.y, ground_y)
	if exotic_free_drive:
		world.region.metro.update_detail_altitude(agl, flight.airborne)
	var now := Time.get_ticks_usec()
	frame_diagnostics.sample_at(now)
	if exotic_free_drive and not clean_free_drive and not is_instance_valid(auto_benchmark): _sample_feed_route(now)
	if exotic_free_drive:
		var offset := absf(craft.position.z - 3328.0)
		var on_avenue := absf(craft.position.x - 1050.0) < 22.0
		var approach := on_avenue and offset >= 16.0 and offset < 105.0 and signf(craft.position.z-3328.0) * craft.velocity.z < -2.5
		if approach and depot_last_frame >= 0:
			depot_approach_peak_ms = maxf(depot_approach_peak_ms, float(now-depot_last_frame) / 1000.0)
		var inside := on_avenue and offset < 16.0
		if inside and depot_inside and depot_last_frame >= 0:
			var interval := float(now - depot_last_frame) / 1000.0
			depot_peak_ms = maxf(depot_peak_ms, interval)
			depot_over_33 += int(interval >= 33.0)
		elif inside and not depot_inside:
			depot_peak_ms = 0.0
			depot_over_33 = 0
		depot_inside = inside
		depot_last_frame = now
	diagnostics_timer += delta
	if diagnostics_timer >= 0.55 or frame_caption.is_empty():
		diagnostics_timer = 0.0
		frame_caption = frame_diagnostics.caption()
		if exotic_free_drive:
			var metro = world.region.metro
			var calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			var detail: String = metro.DETAIL_BAND_LABELS[metro.detail_band] if metro.adaptive_detail else "Stock"
			frame_caption += "\n%s · %d draws · %d+%d tiles · %d built" % [
				detail, calls, metro.residents.size(), metro.horizon.size(), metro.allocated]
			if not feed_route_result.is_empty():
				frame_caption += "\n" + feed_route_result
			elif feed_route_direction != 0:
				frame_caption += "\nRoute · %d baked · %d merged" % [metro.feed_hits,metro.mounted_block_pages]
			elif depot_peak_ms > 0.0:
				frame_caption += "\nDepot %.1f ms worst · Approach %.1f ms · %d ≥33 ms · %d ready" % [depot_peak_ms,depot_approach_peak_ms,depot_over_33,metro.depot_hits]
	display_timer += delta
	if display_timer >= 0.18:
		display_timer = 0.0
		var alt := agl
		if gear.refusal_time > 0.0:
			flight_status.text = gear.refusal
		elif gear.state == OFFTRAIL.LANDED:
			if flight.ceiling <= 0.0:
				flight_status.text = "On skids · Tap Hover" if walk_controls.touch_mode else "On skids · Q to hover"
			else:
				flight_status.text = "On skids · Lift to take off" if walk_controls.touch_mode else "On skids · Q to take off"
		elif gear.state == OFFTRAIL.SETTLE:
			flight_status.text = "Extending landing gear" if gear.down < .999 else "Settling onto skids"
		elif gear.state == OFFTRAIL.APPROACH:
			flight_status.text = "Landing approach · %.1f m above ground" % alt
		elif flight.airborne:
			flight_status.text = "%s  ·  %.1f m above ground  ·  %+.1f m/s" % [
				("Landing" if flight.landing else ("Skimming" if flight.rank == "C" else "Flight")), alt, flight.vertical_speed]
		elif flight.ceiling > 0.0:
			flight_status.text = FLIGHT.label(flight.rank) + ("  ·  Hold Lift" if walk_controls.touch_mode else "  ·  Q climb / Z descend")
		elif gear.ready:
			flight_status.text = "Ground hover · Stop and tap Land" if walk_controls.touch_mode else "Ground hover · Stop and press Z to land"
		else:
			flight_status.text = "Road hover  ·  Class " + flight.rank
		minimap.set_vehicle(craft.position, - craft.basis.z)
		var destination = _active_gate()
		minimap.show_gate(destination, destination != Vector2.ZERO)
		metrics.text = "%s   ·   %d km/h   ·   %d FPS\n%s" % [
			world.district(craft.position), roundi(absf(speed) * 3.6), Engine.get_frames_per_second(), "" if clean_free_drive else frame_caption]

func _active_gate() -> Vector2:
	if trial.running: return trial.target()
	if courier.running: return courier.target()
	if service.carrying: return service.gate()
	if not street_feed.id.is_empty():
		return street_feed.next()
	if career:
		for id in HOME.CHAPTER_RACES:
			if not profile.street_wins.has(id):
				return race_starts[id]
		if not profile.homes.has("prairie_house"):
			return HOME.HOMES.prairie_house.bay
		if not profile.street_wins.has("forge_benchmark"):
			return race_starts["forge_benchmark"]
	return Vector2.ZERO

func _housing_target() -> String:
	if inside_home != "" and is_instance_valid(home):
		var area: String = home.target(player.position)
		return "" if area.is_empty() else "home:" + area
	if not driving:
		if home_parked.is_empty(): return ""
		var door: Vector2 = HOME.HOMES[home_parked].door
		var here: = Vector2(player.position.x, player.position.z)
		return "home:visit" if here.distance_to(door) < 2.57 else ""
	if trial.running or courier.running or service.carrying or absf(speed) > 2.45 or flight.airborne: return ""
	var point: = Vector2(craft.position.x, craft.position.z)
	if street_feed.running: return "home:cancel"
	for id: String in HOME.HOMES:
		if point.distance_to(HOME.HOMES[id].bay) < 3.6: return "home:park:" + id
	if not street_feed.id.is_empty(): return "home:cancel"
	for id: String in race_starts:
		if point.distance_to(race_starts[id]) < 11.5: return "home:race:" + id
	return ""

func _home_action(target: String) -> void :
	var key: = target.get_slice(":", 1)
	match key:
		"park": _park_at_home(target.get_slice(":", 2))
		"visit":
			if profile.homes.has(home_parked): _enter_home()
			else: _open_home_panel("deed")
		"exit": _leave_home()
		"race": _post_run(target.get_slice(":", 2))
		"cancel":
			street_feed.clear()
			notice = "Street run cleared."
			notice_time = 4.0
		_: _open_home_panel(key)

func _park_at_home(id: String) -> void :
	if not HOME.HOMES.has(id) or not driving: return
	home_parked = id
	parked_shop = ""
	var d: Dictionary = HOME.HOMES[id]
	var side: Vector2 = d.front
	var bay: = HOME_FRONT.spawn(world.region, id, "bay")
	craft.position = bay + Vector3.UP * 0.63
	craft.rotation.y = atan2( - side.x, - side.y)
	craft.velocity = Vector3.ZERO
	speed = 0.0
	var foot: = bay + Vector3( - side.x * 1.4, 0.91, 0.0)
	_put_player_on_foot(foot, atan2(side.x, side.y))
	_refresh_market_hud()

func _enter_home() -> void :
	if driving or home_parked.is_empty() or inside_home != "" or not profile.homes.has(home_parked): return
	var id: = home_parked
	entering_shop = "home:" + id
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)
	walk_controls._reset_center()
	walk_controls.set_process_input(false)
	walk_controls.hide()
	$Controls.hide()
	display.hide()
	shop_transition.open(HOME.HOMES[id].name, HOME.HOMES[id].color)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.26).timeout
	home = HOME_ROOM.new()
	add_child(home)
	home.build(id, profile)
	inside_home = id
	_sync_home_display()
	_sync_garage_lights()
	world.hide()
	shop_street.hide()
	$Garage.hide()
	craft.hide()
	mood.set_active(false)
	$Sun.hide()
	$Environment.environment = home.camera_environment()
	_put_player_on_foot(home.position + HOME_ROOM.SPAWN, 0.0)
	walk_controls.set_process_input(false)
	await get_tree().process_frame
	shop_transition.hide()
	entering_shop = ""
	display.show()
	walk_controls.set_process_input(true)
	_refresh_market_hud()

func _leave_home() -> void :
	if inside_home.is_empty() or not is_instance_valid(home): return
	var side: Vector2 = HOME.HOMES[inside_home].front
	var p: = HOME_FRONT.spawn(world.region, inside_home, "door", 0.91) + Vector3(side.x * 1.11, 0.0, 0.0)
	var old: = home
	home = null
	inside_home = ""
	remove_child(old)
	old.queue_free()
	world.show()
	shop_street.show()
	$Garage.show()
	craft.show()
	$Sun.show()
	$Environment.environment = dusk_env if dusk_on else neutral_env
	mood.set_active(dusk_on)
	_put_player_on_foot(p, atan2( - side.x, - side.y))
	_refresh_market_hud()

func _open_home_panel(mode: String, tip: = "") -> void :
	var id: = inside_home if inside_home != "" else home_parked
	if not HOME.HOMES.has(id): return
	var d: Dictionary = HOME.HOMES[id]
	var opts: Array = []
	var heading: String = d.name
	var body: = """%s
%d CR available.""" %[d.address, profile.balance]
	home_options_mode = mode
	match mode:
		"deed":
			body += "\nPark out front, use the race feed, and display earned trophies."

			if id == "prairie_house": body += " Includes a workshop bay for a second craft."
			if career and id == "prairie_house":
				body += "\nDistrict runs completed: %d/%d." % [profile.career_wins(), HOME.CHAPTER_RACES.size()]
			opts.append(["buy", "Buy deed · %d CR" % d.price])
			opts.append(["run:" + d.race, "Try the nearby street run"])
		"feed":
			heading = "Underground race feed"
			var r: Dictionary = HOME.RACES[d.race]
			body = "%s · Solo street sprint · %.0f sec · %d CR per finish. Follow the gold pin after you leave." % [r.name, r.limit, r.reward]
			if profile.street_times.has(d.race):
				body += """
Best: %.2f sec · %d finishes.""" %[profile.street_times[d.race], profile.street_wins[d.race]]
			opts.append(["run:" + d.race, "Post this run"])
		"finish":
			heading = "Home finishes"
			var done: bool = profile.homes[id].upgrade
			body += """
""" + (str(d.up_name) + " is installed." if done else "Upgrade the floor and feature wall. No racing stats change.")
			if not done: opts.append(["upgrade", "Install %s · %d CR" % [d.up_name, d.up_price]])
		"trophy":
			heading = "Trophy shelf"
			body = "Display a cup you earned from a street sprint. It stays here between sessions."
			if profile.street_wins.is_empty(): body += "\nYou haven’t earned a cup yet. Try the race feed."

			for cup: String in profile.street_wins:
				opts.append(["cup:" + cup, "Set out " + str(HOME.RACES[cup].trophy)])
			if not str(profile.homes[id].trophy).is_empty(): opts.append(["cup:", "Clear the shelf"])
		"display":
			heading = "Workshop display bay"
			body = "Display a craft you own without changing what you drive."
			var ids: Array = []
			for craft_id: String in profile.owns:
				if craft_id != profile.craft and CATALOG.ITEMS[craft_id].kind == "craft": ids.append(craft_id)
			if ids.is_empty(): body += "\nBuy another craft at Talon Motors to fill this bay."

			else:
				var current: String = profile.homes[id].display
				var ix: = ids.find(current)
				var next: String = ids[(ix + 1) % ids.size()]
				body += """
Currently: """ + ("empty" if current.is_empty() else str(CATALOG.ITEMS[current].name))
				opts.append(["display:" + next, "Display " + str(CATALOG.ITEMS[next].name)])
				if not current.is_empty(): opts.append(["display:", "Clear display bay"])
	if tip != "": body += """

""" + tip
	var already: bool = home_panel.showing()
	player.velocity = Vector3.ZERO
	walk_controls._reset_center()
	walk_controls.set_process_input(false)
	walk_controls.hide()
	$Controls.hide()
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)
	if not already: old_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	display.hide()
	home_panel.open(heading, body, opts)

func _close_home_panel() -> void :
	if not home_panel.showing(): return
	home_panel.close()
	display.show()
	Input.mouse_mode = old_mouse
	if not driving:
		player.set_physics_process(true)
		player.set_process_unhandled_input(true)
		walk_controls._reset_center()
		walk_controls.set_process_input(true)
		walk_controls.visible = walk_controls.touch_mode
		$Controls.visible = not walk_controls.touch_mode
	_refresh_market_hud()

func _home_selection(key: String) -> void :
	if not home_panel.showing(): return
	var id: = inside_home if inside_home != "" else home_parked
	if key == "close":
		_close_home_panel()
	elif key == "buy":
		var result: String = profile.buy_home(id)
		if profile.homes.has(id):
			if career:
				_update_career_markers()
				if id == "prairie_house": return_button.text = "Recover to home"
			_close_home_panel()
			_enter_home()
		else: _open_home_panel("deed", result)
	elif key == "upgrade":
		var result: String = profile.buy_home_upgrade(id)
		home.apply(profile)
		_open_home_panel("finish", result)
	elif key.begins_with("cup:"):
		if profile.set_home_trophy(id, key.get_slice(":", 1)): home.apply(profile)
		_close_home_panel()
	elif key.begins_with("display:"):
		if profile.assign_home_display(id, key.get_slice(":", 1)): _sync_home_display()
		_open_home_panel("display")
	elif key.begins_with("run:"):
		_close_home_panel()
		if inside_home != "": _leave_home()
		_post_run(key.get_slice(":", 1))

func _post_run(id: String) -> void :
	if service.carrying:
		notice = "Unload or return your shipment before racing."
		notice_time = 4.0
		return
	if career and id == "forge_benchmark" and not profile.homes.has("prairie_house"):
		notice = "FORGE trials are invite only. Finish the underground chapter first."
		notice_time = 5.0
		return
	if street_feed.arm(id):
		notice = "Run posted. Follow the gold pin."
		notice_time = 4.0
		if driving: _refresh_market_hud()

func _sync_home_display() -> void :
	if inside_home != "prairie_house" or not is_instance_valid(home): return
	if is_instance_valid(home.display_craft):
		var old: Node3D = home.display_craft
		home.remove_child(old)
		old.queue_free()
		home.display_craft = null
	var id: String = profile.homes[inside_home].display
	if id.is_empty() or not CATALOG.ITEMS.has(id): return
	var item: Dictionary = CATALOG.ITEMS[id]
	var n: Node3D
	if item.has("model"): n = LIBRARY_CRAFT.make(id, false)
	if n == null:
		if id == "forge07": n = FORGE_07.make(false)
		elif id == "violet": n = VIOLET.make(false)
		else: n = (KITE if id == "kite" else STARTER_VISUAL).instantiate() as Node3D
	n.position = HOME_ROOM.PAD + Vector3.UP * 0.54
	n.name = "HomeDisplay_" + id
	home.display_craft = n
	home.add_child(n)
