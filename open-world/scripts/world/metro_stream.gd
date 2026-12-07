extends Node3D


const FORGE_SITES = preload("res://scripts/world/forge_sites.gd")
const BIOME := preload("res://scripts/world/biome_plan.gd")
const FOREST_FLOOR := preload("res://scripts/world/forest_floor.gd")
const CROPS := preload("res://scripts/world/country_fields.gd")
const BIOME_TILE := preload("res://scripts/world/biome_tiles.gd")
const RALLY := preload("res://scripts/world/rally_terrain.gd")
const SUNBREAK := preload("res://scripts/world/sunbreak_dunes.gd")
const SCENIC_SITES := preload("res://scripts/world/scenic_sites.gd")
const SHORE: = preload("res://scripts/world/metro_shore.gd")
const YARDS: = preload("res://scripts/world/metro_yards.gd")
const V45_ART := preload("res://scripts/world/v45_art.gd")
const TEST_ASPHALT := Rect2(1046.,2548.,8.,129.)
const ART_WALK := Rect2(1061.1,2636.4,5.2,14.9)
const ART_FACES := [["front_bay", Vector2(1075.6,2638.0)],["front_prism", Vector2(1075.6,2662.0)]]
const ROAD_HOMES := preload("res://scripts/world/roadside_homes.gd")
const HOME: = preload("res://scripts/housing/home_catalog.gd")
const HOME_FRONT: = preload("res://scripts/housing/home_frontage.gd")
const LIB_NATURE: = preload("res://scripts/world/library_landscape.gd")
const DEST: = preload("res://scripts/world/destination_access.gd")
const PARKS: = preload("res://scripts/world/trailer_parks.gd")
const PROP_KIT: = preload("res://scripts/world/street_prop_models.gd")
const PROPS: = preload("res://scripts/world/neighborhood_props.gd")
const ACCESS: = preload("res://scripts/world/rural_access.gd")
const VERGE: = preload("res://scripts/world/metro_verges.gd")
const DRESS: = preload("res://scripts/world/metro_landmarks.gd")
const P: = preload("res://scripts/world/metro_plan.gd")
const POOL: = preload("res://scripts/world/visual_tile_pool.gd")
const B: = preload("res://scripts/world/city_batch.gd")
const FOLIAGE: = preload("res://scripts/world/landscape_assets.gd")
const LIMIT: = 25
const FAR_LIMIT: = 24
# Experiment only: preload the five cells entering the near window at Depot.
const DEPOT_BOUNDARY := 3328.0
const DEPOT_X := 1050.0
const DEPOT_PREFETCH := 115.0
const DEPOT_STAGES := 7
const DEPOT_SLICE_US := 3500
const DEPOT_SLICED_PREFETCH := 155.0
const BLOCK := preload("res://scripts/world/trinity_block_merge.gd")
const FEED_CODEC := preload("res://scripts/world/trinity_feed_codec.gd")
const FEED := preload("res://scripts/world/trinity_feed_cell.gd")
const FEED_PREFETCH := 188.0
const FEED_ROUTE_N := 2585.0
const FEED_ROUTE_S := 3652.0

class BuildPacer extends Node:
	signal next_slice
	var start_us := 0
	var done := false

	func due() -> bool:
		return Time.get_ticks_usec() - start_us >= DEPOT_SLICE_US
# This experiment changes visibility of decorative layers only, never residency.
const DETAIL_RANGES := {
	"Metro planted verges and fixtures": Vector2(305., 24.),
	"Street-level reveals and furnishings": Vector2(310., 24.),
	"Neighborhood props": Vector2(295., 24.),
	"Freight doors": Vector2(295., 24.),
}
# Camera-to-batch-center meters. Low flight opens the view between the two
# more aggressive profiles. Static shells, navigable surfaces and collision
# never enter this allowlist; only full flight ranges the grouped facade glass.
enum DetailBand { GROUND, LOW_AIR, FULL_FLIGHT }
const DETAIL_BAND_LABELS := ["Ground", "Low Air", "Full Flight"]
const ADAPTIVE_RANGES := {
	"Metro planted verges and fixtures": [240.0, 305.0, 195.0],
	"Street-level reveals and furnishings": [255.0, 310.0, 225.0],
	"Neighborhood props": [220.0, 295.0, 180.0],
	"Freight doors": [255.0, 295.0, 225.0],
	"Metro opaque glazing": [0.0, 0.0, 650.0],
}
const ADAPTIVE_MARGIN := 24.0
var adaptive_detail := false
var detail_band := DetailBand.GROUND
const RANGE_META := &"detail_range_baseline"
var detail_ranges_enabled := false
const ROAD_CELL: = 64.0
const MARK: = Color("#e3d5b2")
const ASPHALT: = Color("#4c5158")
const TOWER: = Vector2(925, 3045)
const GATE_SIGNS: = [
	[Vector2(-1061, 371), "WEST  /  STOCKYARD & PRAIRIE", PI * 0.5], 
	[Vector2(420, 1302), "NORTH  /  TRINITY CENTER", PI * 0.35], 
	[Vector2(-611, 1360), "METROPLEX  /  NORTH BELT", PI], 
	[Vector2(1071, 2548), "TRINITY CENTER  /  DOWNTOWN", PI], 
	[Vector2(-3817, 2290), "STOCKYARD  /  FREIGHT DISTRICT", PI * 0.5], 
	[Vector2(-3030, 3984), "ELM RESERVOIR  /  SHORE DRIVE", PI], 
	[Vector2(1623, 4125), "UNIVERSITY  /  NORTH BELT", PI * 0.6], 
	[Vector2(2171, 2229), "AVIATION COMMONS  /  EXIT 08", PI * 0.6], 
	[Vector2(-4526, 3058), "PRAIRIE COLONIES  /  WEST LOOP", PI * 0.5]
]
var land_source: Node3D
var parcels: = {}
var landmarks: Array[Dictionary] = []
var landmark_cells: Dictionary = {}
var trailer_lots: Array = []
var park_cells: Dictionary = {}
var destination_lanes: Array = []
var home_approaches: Array = HOME.connectors()
var arrival_cells: Dictionary = {}
var scenic_arrivals: Dictionary = {}
var greenway_profiles: Array[Dictionary] = []
var buckets: = {}
var junctions: = {}
var residents: = {}
var horizon: = {}
var near_cache: = POOL.new(8)
var horizon_cache: = POOL.new(8)
var peak_horizon: = 0
var horizon_keys: Array[Vector2i] = []
var allocated: = 0
var peak: = 0
var route_meters: = 0.0
var road_count: = 0
var metro_grass: ShaderMaterial
var last_key: = Vector2i(10000, 10000)
var last_lead: = Vector2i(10000, 10000)
var next_keys: Array[Vector2i] = []

var depot_staged := false
var depot_sliced := false
var feed_enabled := false
var merge_block_meshes := false
var seed_lab_feed := false
# Used only by the self-driving lap benchmark to compare rendering while
# turning, without swapping tile sets or cold-building scenery in one mode.
var lab_pin_active := false
var lab_pin_center := Vector2.ZERO
var mounted_block_pages := 0
var feed_boundary := INF
var feed_hits := 0
var feed_pages := 0
var feed_fallbacks := 0
var feed_requests := {}
var feed_wanted := {}
var lab_retiring: Array = []
var depot_pacer: BuildPacer
var depot_prepared: Dictionary = {}
var depot_pending: Dictionary = {}
var depot_direction := 0
var depot_hits := 0
var depot_stage_count := 0
var depot_stage_max_us := 0
var depot_attach_max_us := 0
var depot_phase_peak: Dictionary = {}

func set_depot_staged(enabled: bool, sliced := false, baked := false) -> void:
	var want_feed := enabled and sliced and baked
	if depot_staged == enabled and depot_sliced == (enabled and sliced) and feed_enabled == want_feed: return
	_clear_depot_stage()
	depot_staged = enabled
	depot_sliced = enabled and sliced
	feed_enabled = want_feed
	_reset_run_counters()

func _reset_run_counters() -> void:
	mounted_block_pages = 0
	feed_hits = 0
	feed_pages = 0
	feed_fallbacks = 0
	depot_hits = 0
	depot_stage_count = 0
	depot_stage_max_us = 0
	depot_attach_max_us = 0
	depot_phase_peak.clear()

func clear_lab_tiles() -> void:
	# Preview-only. Drop the old window before building the new one; do not
	# duplicate or tear down the full world, craft, cameras, or UI.
	_clear_depot_stage()
	_reset_run_counters()
	lab_retiring = residents.values()+horizon.values()+near_cache.entries.values()+horizon_cache.entries.values()
	residents.clear()
	horizon.clear()
	for pool in [near_cache,horizon_cache]:
		pool.entries.clear()
		pool.recent.clear()
		pool.hits=0
	last_key = Vector2i(10000,10000)
	last_lead = last_key
	next_keys.clear()
	horizon_keys.clear()
	for i in lab_retiring.size():
		var tile: Node3D = lab_retiring[i]
		if is_instance_valid(tile):
			if tile.get_parent() == self: remove_child(tile)
			tile.free()
		if i % 3 == 2: await get_tree().process_frame
	lab_retiring.clear()
	allocated = 0
	peak = 0
	peak_horizon = 0

func lab_window_ready() -> bool:
	return not next_keys.is_empty() and residents.size() == next_keys.size() and horizon.size() == horizon_keys.size()

func _begin_feed_load(id: Vector2i) -> void:
	if feed_wanted.has(id) or not FEED.includes(id): return
	var path := FEED.path_for(id)
	feed_wanted[id] = path
	if feed_requests.has(path): return
	if not ResourceLoader.exists(path) or feed_requests.size() >= 10: return
	# A route reset may have left the engine finishing a read from the old
	# scene. Inherit that request instead of submitting it a second time.
	var existing := ResourceLoader.load_threaded_get_status(path)
	if existing == ResourceLoader.THREAD_LOAD_IN_PROGRESS or existing == ResourceLoader.THREAD_LOAD_LOADED:
		feed_requests[path] = true
	elif ResourceLoader.load_threaded_request(path,"",false) == OK:
		feed_requests[path] = true

func _take_feed(id: Vector2i) -> Variant:
	var path: String = feed_wanted.get(id,"")
	if not feed_requests.has(path): return null
	var status := ResourceLoader.load_threaded_get_status(path)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return false
	feed_requests.erase(path)
	if status != ResourceLoader.THREAD_LOAD_LOADED: return null
	var asset := ResourceLoader.load_threaded_get(path)
	return asset if asset is FEED and asset.valid_for(id) else null

func _drain_unwanted_feeds() -> void:
	for path: String in feed_requests.keys():
		if path in feed_wanted.values(): continue
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS: continue
		if status == ResourceLoader.THREAD_LOAD_LOADED: ResourceLoader.load_threaded_get(path)
		feed_requests.erase(path)

func _clear_depot_stage() -> void:
	if is_instance_valid(depot_pacer):
		depot_pacer.free()
		depot_pacer = null
	if not depot_pending.is_empty():
		depot_pending.host.free()
		depot_pending.clear()
	for host: Node3D in depot_prepared.values():
		host.free()
	depot_prepared.clear()
	depot_direction = 0
	feed_boundary = INF
	feed_wanted.clear()

func _prefetch_depot(at: Vector2, ahead: Vector2) -> void:
	var delta := ahead - at
	if absf(at.x - DEPOT_X) > 22.0 or absf(delta.y) < 4.0 or absf(delta.x) > absf(delta.y) * 0.35:
		if depot_direction != 0: _clear_depot_stage()
		return
	var direction := int(signf(delta.y))
	if depot_direction != 0 and direction != depot_direction:
		_clear_depot_stage()
	var boundary := DEPOT_BOUNDARY
	if feed_enabled:
		if at.y < FEED_ROUTE_N-100.0 or at.y > FEED_ROUTE_S+100.0:
			if depot_direction != 0: _clear_depot_stage()
			return
		var cell := _key(at)
		boundary = float(cell.y + int(direction > 0))*P.TILE
		if boundary != feed_boundary:
			_clear_depot_stage()
			feed_boundary = boundary
	if (boundary - at.y) * direction <= 0.0:
		if absf(at.y - boundary) > 10.0 and depot_direction != 0: _clear_depot_stage()
		return
	var range_m := FEED_PREFETCH if feed_enabled else (DEPOT_SLICED_PREFETCH if depot_sliced else DEPOT_PREFETCH)
	if absf(at.y - boundary) > range_m: return
	depot_direction = direction
	if depot_pending.is_empty():
		var new_center := _key(Vector2(DEPOT_X, boundary + direction))
		var row := new_center.y + direction * 2
		var todo: Array[Vector2i] = []
		for offset: int in [0, -1, 1, -2, 2]:
			var id := Vector2i(new_center.x + offset, row)
			if residents.has(id) or near_cache.entries.has(id) or depot_prepared.has(id) or not _supported(id): continue
			todo.append(id)
			if feed_enabled: _begin_feed_load(id)
		for id in todo:
			var recipe: Variant = _take_feed(id) if feed_enabled else null
			if recipe is bool: continue # Reading in the background; never block the physics tick.
			var host := Node3D.new()
			host.name = "Metro tile %s" % id
			depot_pending = {"host":host,"id":id,"phase":0,"plants":{"oak_full":[]},"lanes":[],"fixtures":[],"recipe":recipe}
			if feed_enabled and recipe == null: feed_fallbacks += 1
			break
	if depot_pending.is_empty(): return
	var start := Time.get_ticks_usec()
	var phase: int = depot_pending.phase
	if depot_sliced:
		if depot_pacer == null:
			depot_pacer = BuildPacer.new()
			depot_pacer.start_us = start
			_build_sliced(depot_pending.host, depot_pending.id, depot_pending, depot_pacer)
		else:
			depot_pacer.start_us = start
			depot_pacer.next_slice.emit()
	else:
		await _build_part(depot_pending.host, depot_pending.id, depot_pending, phase)
		depot_pending.phase += 1
	var elapsed := Time.get_ticks_usec() - start
	depot_stage_max_us = maxi(depot_stage_max_us, elapsed)
	depot_phase_peak[phase] = maxi(depot_phase_peak.get(phase, 0), elapsed)
	depot_stage_count += 1
	if (depot_pacer != null and depot_pacer.done) or (not depot_sliced and depot_pending.phase == DEPOT_STAGES):
		depot_prepared[depot_pending.id] = depot_pending.host
		depot_pending = {}
		if depot_pacer != null:
			depot_pacer.free()
			depot_pacer = null

func _build_sliced(host: Node3D, k: Vector2i, state: Dictionary, pacer: BuildPacer) -> void:
	var recipe: Resource = state.recipe
	for i in DEPOT_STAGES:
		state.phase = i
		if pacer.due(): await pacer.next_slice
		if recipe != null and i in [1,2]:
			if i == 1:
				await _apply_feed(host, state, recipe, pacer)
			continue
		await _build_part(host, k, state, i, pacer)
	pacer.done = true

func _apply_feed(host: Node3D, state: Dictionary, recipe: Resource, pacer: BuildPacer = null) -> void:
	# Deep copy planner inputs: phases after 2 mutate arrays while refining scenery.
	for key: String in ["plants","lanes","fixtures"]:
		state[key] = recipe.plan[key].duplicate(true)
	for key in recipe.tile_metadata:
		var field: Variant = recipe.tile_metadata[key]
		host.set_meta(key,field.duplicate(true) if field is Array or field is Dictionary else field)
	var block: MeshInstance3D = null
	if merge_block_meshes and not recipe.merged_block.is_empty():
		if pacer != null and pacer.due(): await pacer.next_slice
		block = BLOCK.mount(recipe.merged_block)
		if block != null:
			host.add_child(block)
			host.set_meta("merged_block",true)
			mounted_block_pages += 1
	for page: Dictionary in recipe.pages:
		if block != null and BLOCK.replaces(page): continue
		if pacer != null and pacer.due(): await pacer.next_slice
		var node := FEED_CODEC.mount(page)
		if node == null:
			push_error("Invalid baked Trinity page")
			continue
		host.add_child(node)
		feed_pages += 1
	host.set_meta("prebaked_trinity",true)

func _exit_feed() -> void:
	# Collect completed requests without a wait; Godot owns any reads still in flight.
	feed_wanted.clear()
	_drain_unwanted_feeds()

func _key(p: Vector2) -> Vector2i:
	return Vector2i((p / P.TILE).floor())

func _bucket(p: Vector2) -> Vector2i:
	return Vector2i((p / ROAD_CELL).floor())

func setup(owner_region: Node3D) -> void :
	name = "Trinity Metroplex"
	land_source = owner_region
	metro_grass = land_source.grass_material.duplicate()
	metro_grass.set_shader_parameter("metro_tint", 1.0)
	metro_grass.set_shader_parameter("prairie_turf", preload("res://assets/city/materials/grass.png"))
	metro_grass.set_shader_parameter("rally_micro",RALLY.SURFACE)
	metro_grass.set_shader_parameter("ironcap_area",RALLY.uniform_for(0))
	metro_grass.set_shader_parameter("copper_area",RALLY.uniform_for(1))
	metro_grass.set_shader_parameter("chalk_area",RALLY.uniform_for(2))
	for id: String in P.ROUTES:
		for raw: Array in P.ROUTES[id][2]:
			var n: = P.raw(raw)
			junctions[n] = int(junctions.get(n, 0)) + 1
		var line: = P.path(id, true)
		var width: float = P.ROUTES[id][0]
		var express: bool = P.ROUTES[id][1] == "express"
		var meters: = 0.0
		for i in range(1, line.size()):
			var a: = line[i - 1]
			var b: = line[i]
			var ta: = (b - line[maxi(i - 2, 0)]).normalized()
			var tb: = (line[mini(i + 1, line.size() - 1)] - a).normalized()
			var piece: = [a, b, width, express, ta, tb, meters, P.ROUTES[id][1], id]
			var k: = _key((a + b) * 0.5)
			if not parcels.has(k): parcels[k] = []
			parcels[k].append(piece)
			var pad: = Vector2.ONE * (width * 0.5 + 29.0)
			var lo: = _bucket(a.min(b) - pad)
			var hi: = _bucket(a.max(b) + pad)
			for x in range(lo.x, hi.x + 1):
				for z in range(lo.y, hi.y + 1):
					k = Vector2i(x, z)
					if not buckets.has(k): buckets[k] = []
					buckets[k].append(piece)
			meters += a.distance_to(b)
		road_count += line.size() - 1
		route_meters += meters
	for p in junctions.keys():
		if int(junctions[p]) < 2: junctions.erase(p)
	landmarks = DRESS.select(land_source, clearance)
	for site in landmarks:
		var id: Vector2i = site.key
		if not landmark_cells.has(id): landmark_cells[id] = []
		landmark_cells[id].append(site)
	destination_lanes = DEST.plan(self)
	for route in destination_lanes:
		var id: Vector2i = route.owner
		if not arrival_cells.has(id): arrival_cells[id] = []
		arrival_cells[id].append(route)
	for route: Dictionary in SCENIC_SITES.outpost_paths(self):
		if route.has("greenway_profile"): greenway_profiles.append(route.greenway_profile)
		var id: Vector2i = route.owner
		if not arrival_cells.has(id): arrival_cells[id] = []
		if not scenic_arrivals.has(id): scenic_arrivals[id] = []
		arrival_cells[id].append(route)
		scenic_arrivals[id].append(route)
		destination_lanes.append(route)
	trailer_lots = PARKS.plan(self)
	for lot in trailer_lots:
		var home: Vector2i = lot.key
		if not park_cells.has(home): park_cells[home] = []
		park_cells[home].append(lot)

func clearance(p: Vector2) -> float:
	var best: = 32.0
	for r in buckets.get(_bucket(p), []):
		var q: = Geometry2D.get_closest_point_to_segment(p, r[0], r[1])
		best = minf(best, q.distance_to(p) - float(r[2]) * 0.5)
	return best

func drive_height(p: Vector2, natural: float) -> float:
	var envelope: = smoothstep(145.0, 240.0, P.extension(p)) * smoothstep(2120.0, 2240.0, p.y)
	if envelope <= 0.0: return natural
	var road: = (1.0 - smoothstep(0.1, 12.0, clearance(p))) * envelope
	return lerpf(natural, maxf(natural, 2.75), road)

func set_detail_ranges(on: bool) -> void:
	if on == detail_ranges_enabled and not adaptive_detail: return
	adaptive_detail = false
	detail_ranges_enabled = on
	_refresh_detail_ranges()

func set_adaptive_detail(on: bool, agl: float, airborne: bool) -> void:
	if on == adaptive_detail and not detail_ranges_enabled: return
	adaptive_detail = on
	detail_ranges_enabled = false
	detail_band = _band_for_height(agl, airborne, DetailBand.GROUND)
	_refresh_detail_ranges()

func update_detail_altitude(agl: float, airborne: bool) -> void:
	if not adaptive_detail: return
	var band := _band_for_height(agl, airborne, detail_band)
	if band == detail_band: return
	detail_band = band
	_refresh_detail_ranges()

func _band_for_height(agl: float, airborne: bool, prior: DetailBand) -> DetailBand:
	if not airborne: return DetailBand.GROUND
	if agl >= 36.0 or (prior == DetailBand.FULL_FLIGHT and agl > 30.0):
		return DetailBand.FULL_FLIGHT
	if agl >= 14.0 or (prior != DetailBand.GROUND and agl > 9.0):
		return DetailBand.LOW_AIR
	return DetailBand.GROUND

func _refresh_detail_ranges() -> void:
	for tile: Node3D in residents.values():
		_apply_detail_ranges(tile)

func _apply_detail_ranges(tile: Node3D) -> void:
	for child: Node in tile.get_children():
		if child is not GeometryInstance3D: continue
		var name_ := String(child.name)
		if not ADAPTIVE_RANGES.has(name_): continue
		var item := child as GeometryInstance3D
		if not item.has_meta(RANGE_META):
			if not DETAIL_RANGES.has(name_) and not adaptive_detail: continue
			item.set_meta(RANGE_META, Vector2(item.visibility_range_end, item.visibility_range_end_margin))
		var limits: Vector2 = item.get_meta(RANGE_META)
		if adaptive_detail:
			var endpoint: float = ADAPTIVE_RANGES[name_][detail_band]
			if endpoint > 0.0:
				limits = Vector2(endpoint, ADAPTIVE_MARGIN)
		elif detail_ranges_enabled and DETAIL_RANGES.has(name_):
			limits = DETAIL_RANGES[name_]
		if item.visibility_range_end != limits.x: item.visibility_range_end = limits.x
		if item.visibility_range_end_margin != limits.y: item.visibility_range_end_margin = limits.y

func stream(at: Vector2, ahead: Vector2) -> void :
	if lab_pin_active:
		at = lab_pin_center
		ahead = lab_pin_center
	if not feed_requests.is_empty(): _drain_unwanted_feeds()
	var k: = _key(at)
	var future: = _key(ahead)
	if k != last_key or future != last_lead:
		last_key = k
		last_lead = future
		next_keys = []
		for z in range(k.y - 2, k.y + 3):
			for x in range(k.x - 2, k.x + 3):
				var id: = Vector2i(x, z)
				if _supported(id): next_keys.append(id)
		if future not in next_keys and _supported(future):
			if next_keys.size() >= LIMIT:
				next_keys.pop_back()
			next_keys.append(future)
		next_keys.sort_custom( func(a: Vector2i, b: Vector2i):
			var ca: = (Vector2(a) + Vector2.ONE * 0.5) * P.TILE
			var cb: = (Vector2(b) + Vector2.ONE * 0.5) * P.TILE
			return minf(ca.distance_squared_to(ahead), ca.distance_squared_to(at)) < minf(cb.distance_squared_to(ahead), cb.distance_squared_to(at)))
		horizon_keys = []
		for z in range(k.y - 3, k.y + 4):
			for x in range(k.x - 3, k.x + 4):
				var id: = Vector2i(x, z)
				if id in next_keys: continue
				if not _land_exists(id): continue
				if horizon_keys.size() < FAR_LIMIT: horizon_keys.append(id)
		for id in horizon.keys():
			if id not in horizon_keys:
				var stale: Node3D = horizon[id]
				horizon_cache.put(self, id, stale)
				horizon.erase(id)
		for id in residents.keys():
			if id not in next_keys:
				var stale: Node3D = residents[id]
				near_cache.put(self, id, stale)
				residents.erase(id)
	for id in next_keys:
		if residents.has(id): continue
		var tile: Node3D = depot_prepared.get(id) if depot_staged else null
		if tile != null:
			depot_prepared.erase(id)
			var attach_started := Time.get_ticks_usec()
			add_child(tile)
			depot_attach_max_us = maxi(depot_attach_max_us, Time.get_ticks_usec() - attach_started)
			depot_hits += 1
			if feed_enabled and tile.has_meta("prebaked_trinity"): feed_hits += 1
			_apply_detail_ranges(tile)
			residents[id] = tile
			peak = maxi(peak, residents.size())
			return
		tile = near_cache.take(id)
		if tile == null:
			tile = Node3D.new()
			tile.name = "Metro tile %s" % id
			add_child(tile)
			_build(tile, id)
			if feed_enabled and FEED.includes(id) and absf(at.x-DEPOT_X) <= 22.0 and absf(ahead.y-at.y) >= 4.0:
				feed_fallbacks += 1
			allocated += 1
		else:
			add_child(tile)
		_apply_detail_ranges(tile)
		residents[id] = tile
		peak = maxi(peak, residents.size())
		return
	for id in horizon_keys:
		if horizon.has(id): continue
		var tile: = horizon_cache.take(id)
		if tile == null:
			tile = Node3D.new()
			tile.name = "Horizon tile %s" % id
			add_child(tile)
			var area: = Rect2(Vector2(id) * P.TILE, Vector2.ONE * P.TILE)
			for district: Rect2 in P.DOMAINS:
				var clip: = area.intersection(district)
				if clip.has_area(): _terrain(tile, clip, 8)
			if parcels.has(id): _road_mesh(tile, parcels[id])
			SCENIC_SITES.mount_horizon(tile,self,id)
			RALLY.mount_spires(tile,self,area,true)
			FORGE_SITES.CAMPUS.mount(tile,area,self,true)
		else:
			add_child(tile)
		horizon[id] = tile
		peak_horizon = maxi(peak_horizon, horizon.size())
		return
	if depot_staged: _prefetch_depot(at, ahead)

func _supported(k: Vector2i) -> bool:
	return parcels.has(k) or _land_exists(k)

func _land_exists(k: Vector2i) -> bool:
	var bounds: = Rect2(Vector2(k) * P.TILE, Vector2.ONE * P.TILE)
	for district: Rect2 in P.DOMAINS:
		if bounds.intersects(district): return true
	return false

func _build(host: Node3D, k: Vector2i) -> void:
	var state := {"plants":{"oak_full":[]},"lanes":[],"fixtures":[]}
	# Only during the explicit covered Route reset, not during a measured
	# run. Seed Baked in both variants with equivalent initial geometry.
	var seed: Resource
	if seed_lab_feed and feed_enabled and FEED.includes(k) and ResourceLoader.exists(FEED.path_for(k)):
		var loaded := ResourceLoader.load(FEED.path_for(k))
		if loaded is FEED and loaded.valid_for(k): seed = loaded
	for step in DEPOT_STAGES:
		if seed != null and step in [1,2]:
			if step==1: await _apply_feed(host,state,seed)
			continue
		await _build_part(host, k, state, step)

func _build_part(host: Node3D, k: Vector2i, state: Dictionary, step: int, pacer: BuildPacer = null) -> void:
	var bounds := Rect2(Vector2(k) * P.TILE, Vector2.ONE * P.TILE)
	var plants: Dictionary = state.plants
	var lanes: Array = state.lanes
	var fixtures: Array = state.fixtures
	match step:
		0:
			for district: Rect2 in P.DOMAINS:
				var clip: = bounds.intersection(district)
				if clip.has_area():
					_terrain(host, clip)
			FORGE_SITES.build(host, bounds, self)
		1:
			if P.in_metro(bounds.get_center()):
				lanes = await _plots(host, k, bounds, plants, fixtures, pacer)
			state.lanes = lanes
		2:
			if parcels.has(k):
				await _roads(host, parcels[k], plants, lanes + destination_lanes + home_approaches, fixtures, pacer)
			await ACCESS.mount_sliced(host, lanes + arrival_cells.get(k, []), land_source.drive_ground, visual_ground.bind(bounds), pacer)
		3:
			PARKS.build(host, park_cells.get(k, []), self)
			LIB_NATURE.park_kit(host, self, bounds)
			HOME_FRONT.build(host, bounds, self)
			HOME_FRONT.wayfinding(host, bounds, self)
			for park: Dictionary in P.TRAILER_PARKS:
				var line: = P.path(park.entry, true)
				if bounds.has_point(line[4]): PARKS.entrance(host, park, self)
		4:
			PROPS.driveways(fixtures, lanes, land_source.drive_ground, clearance)
			fixtures = fixtures.filter( func(item: Dictionary) -> bool:
				var q: Vector3 = item.p
				var r: float = PROP_KIT.MODEL_RADIUS[item.id]
				for tree in plants.oak_full:
					var a: Vector3 = tree[0].origin
					if Vector2(a.x - q.x, a.z - q.z).length_squared() < pow(r + 0.72, 2.0):
						return false
				return true)
			fixtures=fixtures.filter(func(item:Dictionary)->bool: return not _art_reserved(Vector2(item.p.x,item.p.z)) and not _roadside_reserved(Vector2(item.p.x,item.p.z)))
			plants.oak_full=plants.oak_full.filter(func(item:Array)->bool:
				var at:Vector3=item[0].origin
				return not _art_reserved(Vector2(at.x,at.z)) and not _roadside_reserved(Vector2(at.x,at.z)))
			var placed: = PROP_KIT.mount(host, fixtures)
			if not placed.is_empty(): host.set_meta("prop_sites", placed)
			state.placed = placed
		5:
			var exclusions: Array = host.get_meta("rural_footprints", []).duplicate()
			for route:Dictionary in scenic_arrivals.get(k,[]):
				if SCENIC_SITES.ELM.is_site(route.name):
					exclusions.append_array(SCENIC_SITES.ELM.site_footprints())
					break
			for row: Array in SCENIC_SITES.ROADSIDE.STOPS.values():
				var footprint := SCENIC_SITES.ROADSIDE.footprint(row[0])
				if footprint.intersects(bounds): exclusions.append(footprint)
			for row: Array in SCENIC_SITES.TOWN.SITES.values():
				var footprint := SCENIC_SITES.TOWN.reserve(row[0])
				if footprint.intersects(bounds): exclusions.append(footprint)
			for profile: Dictionary in greenway_profiles:
				exclusions.append_array(SCENIC_SITES.GREEN.exclusions(profile,bounds))
			exclusions.append_array(host.get_meta("neighborhood_yards", []))
			for id: String in HOME.HOMES:
				var frontage: = HOME.bounds(id)
				if frontage.intersects(bounds): exclusions.append(frontage)
			for site in FORGE_SITES.SITES:
				if bounds.intersects(site[0]): exclusions.append(site[0])
			var habitat: = LIB_NATURE.plan(self, k, bounds, lanes + destination_lanes, plants, state.placed, exclusions)
			LIB_NATURE.mount(host, habitat)
			BIOME_TILE.populate(host,self,k,bounds,lanes+destination_lanes+home_approaches,exclusions,habitat)
			BIOME_TILE.understory(host,self,k,bounds,lanes+destination_lanes+home_approaches,exclusions)
			await FOREST_FLOOR.mount(host,self,k,bounds,lanes+destination_lanes+home_approaches,exclusions,pacer)
			await CROPS.mount(host,self,bounds,lanes+destination_lanes+home_approaches,exclusions,pacer)
			RALLY.mount_detail(host,self,bounds,exclusions,lanes+destination_lanes+home_approaches)
			RALLY.mount_spires(host,self,bounds)
			state.habitat = habitat
		6:
			var habitat: Dictionary = state.habitat
			SCENIC_SITES.mount(host,self,bounds)
			if not habitat.is_empty(): host.set_meta("library_habitat", habitat)
			if not lanes.is_empty(): host.set_meta("rural_lanes", lanes)
			if not plants.oak_full.is_empty(): FOLIAGE.mount(host, plants, true)
			_signs(host, bounds)
			DEST.signs(host, destination_lanes, bounds, self)
			_mount_art_walk(host,bounds)
			if bounds.has_point(Vector2(-2440, 3895)):
				DRESS.shore_pier(host, land_source, clearance)
			for site in landmark_cells.get(k, []):
				DRESS.attach(host, site, land_source)

func _art_ground(at:Vector2)->float:
	return land_source.drive_ground(at)

func _art_walk_ground(at:Vector2)->float:
	return land_source.drive_ground(at)+.279

func rally_detail_allowed(point:Vector2, forbidden:Array, lanes:Array)->bool:
	if ACCESS.nearest(point,lanes)<4.25: return false
	for row: Variant in forbidden:
		if row is Rect2 and row.grow(1.92).has_point(point): return false
	return true

func _roadside_reserved(point: Vector2) -> bool:
	for row: Array in SCENIC_SITES.GREEN.SITE.values():
		if point.distance_squared_to(row[0])<1024.:
			return true
	for row: Array in SCENIC_SITES.TOWN.SITES.values():
		if SCENIC_SITES.TOWN.reserve(row[0]).has_point(point):
			return true
	for row: Array in SCENIC_SITES.ROADSIDE.STOPS.values():
		if SCENIC_SITES.ROADSIDE.footprint(row[0]).has_point(point):
			return true
	return false

func _art_reserved(point:Vector2)->bool:
	if ART_WALK.grow(1.7).has_point(point):return true
	for item in ART_FACES:
		if point.distance_to(item[1]+Vector2(3.,0.))<9.:return true
	return false

func _art_reserved_rect(rect:Rect2)->bool:
	if rect.intersects(ART_WALK):return true
	for item in ART_FACES:
		if rect.intersects(Rect2((item[1] as Vector2)+Vector2(-2.,-5.5),Vector2(10.,11.))):return true
	return false

func _mount_art_walk(host:Node3D,bounds:Rect2)->void:
	var shelter:=Vector2(1063.2,2643.5)
	if bounds.has_point(shelter):
		V45_ART.mount(host,"metro_roadside",_art_walk_ground,shelter,-PI*.5)
	for item in ART_FACES:
		var anchor:Vector2=item[1]
		if not bounds.has_point(anchor):continue
		var pad:=Vector2(1070.2,anchor.y)
		V45_ART.mount_surface_sample(host,"sidewalk",_art_ground,pad,Vector2(8.7,7.9),-PI*.5,.274)
		var shell_pos:=anchor+Vector2(3.83 if item[0]=="front_bay" else 3.51,0.)
		var at:=Vector3(shell_pos.x, _art_ground(shell_pos)+2.14,shell_pos.y)
		var shell:Array=[]
		B.add(shell,at,Vector3(6.42,4.28,8.92),Color("#a49e8e"))
		B.add(shell,at+Vector3.UP*2.24,Vector3(6.62,.26,9.12),Color("#696764"))
		B.build(host,shell,"Trinity art frontage shell",false,"cast")
		V45_ART.mount(host,item[0],_art_ground,anchor,-PI*.5)
		var body:=StaticBody3D.new()
		body.name="Trinity art shell collision"
		host.add_child(body)
		B.solid(body,at,Vector3(6.3,4.28,8.92))
	var field:=Vector2(-4358.,2364.)
	if bounds.has_point(field) and clearance(field)>3.9:
		V45_ART.mount(host,"country_roadside",_art_ground,field,.17)

func visual_ground(p: Vector2, bounds: Rect2) -> float:
	for district: Rect2 in P.DOMAINS:
		var clip: = bounds.intersection(district)
		if clip.has_point(p):
			var grid := _terrain_grid(clip,16)
			return ACCESS.visual_floor(p, clip, Vector2.ONE * grid, land_source.ground_y)
	return land_source.ground_y(p) - 0.105

func _exit_tree() -> void :
	# A covered test reset can be interrupted by Android quitting the scene.
	# Attached children will be freed by this Node; detached cache entries
	# still require explicit release.
	for node in lab_retiring:
		if is_instance_valid(node) and node.get_parent() == null: node.free()
	lab_retiring.clear()
	_clear_depot_stage()
	_exit_feed()
	near_cache.purge()
	horizon_cache.purge()

func _signs(host: Node3D, bounds: Rect2) -> void :
	var parts: Array = []
	for item in GATE_SIGNS:
		var at: Vector2 = item[0]
		if not bounds.has_point(at): continue
		if clearance(at) < 5.0: continue
		var yaw: float = item[2]
		var basis: = Basis(Vector3.UP, yaw)
		var pos: = Vector3(at.x, land_source.ground_y(at), at.y)
		B.add(parts, pos + Vector3.UP * 5.9, Vector3(18.1, 2.16, 0.3), Color("#496851"), basis)
		for side: float in [-1.0, 1.0]:
			B.add(parts, pos + basis.x * side * 7.3 + Vector3.UP * 2.55, Vector3(0.23, 5.07, 0.28), Color("#77857c"), basis)
			var plaque: = Label3D.new()
			plaque.text = item[1]
			plaque.font_size = 50
			plaque.pixel_size = 0.019
			plaque.outline_size = 2
			plaque.modulate = Color("#f2edd2")
			plaque.position = pos + Vector3.UP * 5.87 + basis.z * side * 0.162
			plaque.rotation.y = yaw if side > 0.0 else yaw + PI
			host.add_child(plaque)
	B.build(host, parts, "Metro directional signs", false, "metal")

func _mesh(host: Node3D, name_: String, v: PackedVector3Array, n: PackedVector3Array, i: PackedInt32Array, c: PackedColorArray, m: Material, tile_uv: = false,uv_scale:=.39) -> void :
	if i.is_empty(): return
	var d: = []
	d.resize(Mesh.ARRAY_MAX)
	d[Mesh.ARRAY_VERTEX] = v
	d[Mesh.ARRAY_NORMAL] = n
	d[Mesh.ARRAY_INDEX] = i
	d[Mesh.ARRAY_COLOR] = c
	if tile_uv:
		var uv: = PackedVector2Array()
		uv.resize(v.size())
		for j in v.size(): uv[j] = Vector2(v[j].x, v[j].z) * uv_scale
		d[Mesh.ARRAY_TEX_UV] = uv
		var tangents:=PackedFloat32Array()
		for normal in n:
			var t:Vector3=(Vector3.RIGHT-normal*normal.x).normalized()
			if t.length_squared()<.01:t=Vector3.FORWARD
			tangents.append_array(PackedFloat32Array([t.x,t.y,t.z,-1.]))
		d[Mesh.ARRAY_TANGENT]=tangents
	var mesh: = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
	mesh.surface_set_material(0, m)
	var item: = MeshInstance3D.new()
	item.name = name_
	item.mesh = mesh
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(item)

func _terrain_grid(r:Rect2, base:int)->int:
	if SHORE.near_water(r) or r.intersects(Rect2(-4950,2410,360,240)): return 32
	if BIOME.UPPER.intersects(r) or BIOME.COAST.intersects(r) or BIOME.MARSH.intersects(r): return maxi(base,32)
	if RALLY.tile_has_rally(r): return 32 if base>=16 else 16
	return base

func _terrain(host: Node3D, r: Rect2, GRID: int = 16) -> void :
	GRID = _terrain_grid(r,GRID)
	var v: = PackedVector3Array(); var i: = PackedInt32Array()
	var n: = PackedVector3Array(); var c: = PackedColorArray()
	var step: = r.size / GRID
	var heights: = PackedFloat32Array()
	var pitch: = GRID + 3
	for z in range(-1, GRID + 2):
		for x in range(-1, GRID + 2):
			heights.append(land_source.ground_y(r.position + step * Vector2(x, z)))
	for z in range(GRID + 1):
		for x in range(GRID + 1):
			var p: = r.position + step * Vector2(x, z)
			var key: = (z + 1) * pitch + x + 1
			var h: = heights[key]
			v.append(Vector3(p.x, h - 0.105, p.y))
			var sx: = (heights[key + 1] - heights[key - 1]) / (step.x * 2.0)
			var sz: = (heights[key + pitch] - heights[key - pitch]) / (step.y * 2.0)
			n.append(Vector3( - sx, 1.0, - sz).normalized())
			var wet: = smoothstep( - 0.72, 1.08, sin(p.x * 0.012 + p.y * 0.007) + 0.56 * cos(p.y * 0.022 - p.x * 0.008))
			var grass: = Color("#8c8151").lerp(Color("#65794b"), wet * 0.92)
			if P.district(p) == "TRINITY CENTER":
				var greenspace: = smoothstep(0.47, 0.7, 0.5 + 0.5 * sin(p.x * 0.024) * sin(p.y * 0.021))
				grass = Color("#817f6d").lerp(Color("#64744e"), greenspace * 0.92)
			grass = BIOME.ground_color(p,grass,clearance(p))
			grass = FOREST_FLOOR.ground_tint(p,grass,clearance(p))
			grass = SHORE.shade(p, h, grass)
			grass = RALLY.shade(p,clearance(p),n[-1],grass)
			grass = SUNBREAK.shade(p,clearance(p),grass)
			grass.a = 1.0 - smoothstep(1.0, 10.0, clearance(p))
			c.append(grass)
			if x < GRID and z < GRID:
				var a: = z * (GRID + 1) + x
				i.append_array([a, a + 1, a + GRID + 1, a + 1, a + GRID + 2, a + GRID + 1])
	_mesh(host, "Prairie terrain", v, n, i, c, metro_grass)
	var walkable := r.intersects(Rect2(-4950, 2410, 360, 240)) or RALLY.tile_has_rally(r)
	if not walkable:
		for row: Array in SCENIC_SITES.ROADSIDE.STOPS.values():
			if r.intersects(SCENIC_SITES.ROADSIDE.footprint(row[0]).grow(32.)):
				walkable = true
				break
	if not walkable:
		for row: Array in SCENIC_SITES.TOWN.SITES.values():
			if r.intersects(SCENIC_SITES.TOWN.reserve(row[0])):
				walkable = true
				break
	if not walkable:
		for row: Array in SCENIC_SITES.GREEN.SITE.values():
			if r.intersects(SCENIC_SITES.GREEN.bounds(row[0])):
				walkable = true
				break
	if host.name.begins_with("Metro tile") and walkable:
		var terrain = host.get_child(-1) as MeshInstance3D
		if terrain != null:
			terrain.create_trimesh_collision()
	var water: = SHORE.build(r)
	_mesh(host, "Trinity and Elm continuous water", water[0], water[1], water[2], water[3], SHORE.material())
	var new_water:=BIOME_TILE.water_area(r)
	var water_name := "Mill Creek wetland pools" if BIOME.MARSH.intersects(r) else "Glasswater and Sunbreak tide"
	_mesh(host,water_name,new_water[0],new_water[1],new_water[2],new_water[3],SHORE.material())
	BIOME_TILE.distant_canopy(host,self,r)
	if r.end.y>=P.NORTH and r.end.x>1280.:
		var wx:=maxf(r.position.x,1280.0)
		var len_x:=r.end.x-wx
		var off:=BIOME_TILE.water_area(Rect2(wx,P.NORTH,len_x,2700.),true)
		_mesh(host,"Open sea past the north edge",off[0],off[1],off[2],off[3],SHORE.material())
	if r.end.x>=P.EAST and r.end.y>BIOME.coast_z(P.EAST):
		var start:=maxf(r.position.y,BIOME.coast_z(P.EAST))
		var off:=BIOME_TILE.water_area(Rect2(P.EAST,start,2400.,r.end.y-start),true)
		_mesh(host,"Open sea past the east edge",off[0],off[1],off[2],off[3],SHORE.material())
		if r.end.y>=P.NORTH:
			off=BIOME_TILE.water_area(Rect2(P.EAST,P.NORTH,2400.,2700.),true)
			_mesh(host,"Open sea horizon",off[0],off[1],off[2],off[3],SHORE.material())

func _road_mesh(host:Node3D,rows:Array)->void:
	var gravel := rows.filter(func(row:Array)->bool: return row[7]=="gravel")
	if not gravel.is_empty():
		_road_section(host,gravel,false,true)
		rows=rows.filter(func(row:Array)->bool: return row[7]!="gravel")
	if rows.is_empty(): return
	if not host.name.begins_with("Metro tile"):
		_road_section(host,rows,false)
		return
	var stocked:Array=[]
	var trial:Array=[]
	for row in rows:
		if row[8]=="Arts & Tower District" and TEST_ASPHALT.has_point((row[0]+row[1])*.5):trial.append(row)
		else:stocked.append(row)
	_road_section(host,stocked,false)
	if not trial.is_empty():
		_road_section(host,trial,true)
		host.set_meta("v45_aged_asphalt_segments",trial.size())

# Separate the overlapping cap meshes at FORGE's shallow-angle internal junctions.
const FORGE_ROAD_JOIN_LIFT := {"FORGE Visitor Court":.012,"FORGE Pilot Access":.019,"FORGE Freight Loop":.007}
func _road_section(host:Node3D,rows:Array,curated:bool,gravel:=false)->void:
	var v: = PackedVector3Array(); var idx: = PackedInt32Array()
	var n: = PackedVector3Array(); var c: = PackedColorArray()
	for row in rows:
		var width: float = row[2]
		var park: bool = row[7] == "park"
		var join_rise:float=FORGE_ROAD_JOIN_LIFT.get(row[8],0.)
		var begin: = v.size()
		for k in 2:
			var pt: Vector2 = row[k]
			var t: Vector2 = row[4 + k]
			var side: = Vector2( - t.y, t.x)
			for sign_: float in [1.0, -1.0]:
				var q: = pt + side * width * 0.5 * sign_
				var rise: float = land_source.ground_y(q)
				v.append(Vector3(q.x, drive_height(q, rise) + 0.095 + join_rise, q.y))
				n.append(Vector3.UP)
				c.append(Color("#b2a184").lerp(Color("#8f7957"),.5+.5*sin(q.x*.18+q.y*.088)) if gravel else (Color("#706d60") if park else ASPHALT))
		idx.append_array([begin, begin + 1, begin + 2, begin + 1, begin + 3, begin + 2])
	if gravel:
		_mesh(host,"Textured county gravel road",v,n,idx,c,ACCESS.surface_material(),true,.36)
		return
	_mesh(host, "Aged asphalt from Surface Library" if curated else "Metro highway ribbons", v, n, idx, c, V45_ART.road_material() if curated else B.material_for("asphalt"),curated,1./4.)
	if not v.is_empty() and host.name.begins_with("Metro tile"):
		var first = Vector2(v[0].x, v[0].z)
		if Rect2(-5100, 2280, 620, 550).has_point(first):
			var road = host.get_child(-1) as MeshInstance3D
			if road != null:
				road.create_trimesh_collision()

func _roads(host: Node3D, rows: Array, plants: Dictionary, lanes: Array, spots: Array, pacer: BuildPacer = null) -> void :
	_road_mesh(host, rows)
	rows=rows.filter(func(row:Array)->bool: return row[7]!="gravel")
	if rows.is_empty(): return
	var tile: Vector2i = _key(rows[0][0].lerp(rows[0][1], .5))
	var intersections: Array[Vector2] = []
	var junction_bounds := Rect2(Vector2(tile) * P.TILE, Vector2.ONE * P.TILE).grow(25)
	for point: Vector2 in junctions:
		if junction_bounds.has_point(point):
			intersections.append(point)
	var paint: Array = []; var hardware: Array = []
	for row in rows:
		if pacer != null and pacer.due(): await pacer.next_slice
		var a: Vector2 = row[0]
		var b: Vector2 = row[1]
		var width: float = row[2]
		var park: bool = row[7] == "park"
		var m: = (a + b) * 0.5
		var d: = a.direction_to(b)
		var left: = Vector2( - d.y, d.x)
		var length: = a.distance_to(b)
		var h: float = land_source.ground_y(m)
		var y: = drive_height(m, h) + 0.125
		var basis: = Basis(Vector3( - left.x, 0, - left.y), Vector3.UP, Vector3(d.x, 0, d.y))
		var bridge: = h < 1.5 and P.water(m)
		var approach = false
		for point: Vector2 in intersections:
			if m.distance_squared_to(point) < 225.0:
				approach = true
				break
		for side: float in [-1.0, 1.0]:
			var q: = m + left * (width * 0.5 - 0.8) * side
			var edge: float = drive_height(q, land_source.ground_y(q)) + 0.119
			if not park and not approach: B.add(paint, Vector3(q.x, edge, q.y), Vector3(0.17, 0.016, length * 0.99), MARK, basis)
			if bridge:
				B.add(hardware, Vector3(q.x, edge + 0.62, q.y), Vector3(0.28, 0.81, length + 0.12), Color("#a19682"), basis)
		if not park and not approach and posmod(floori(float(row[6]) / 9.0), 2) == 0:
			B.add(paint, Vector3(m.x, y, m.y), Vector3(0.21, 0.015, minf(5.6, length * 0.69)), Color("#ddac65"), basis)
			if row[3]:
				for lane: float in [ - 0.235, 0.235]:
					var q: = m + left * width * lane
					var marking: float = drive_height(q, land_source.ground_y(q)) + 0.12
					B.add(paint, Vector3(q.x, marking, q.y), Vector3(0.15, 0.015, minf(5.6, length * 0.69)), MARK, basis)
	# The factory yard has its own curbs, signs, loading markings, and parking.
	var public_rows:=rows.filter(func(row:Array)->bool: return not String(row[8]).begins_with("FORGE Factory") and not row[8] in ["FORGE Visitor Court","FORGE Freight Loop","FORGE Pilot Access"])
	var street: Array = await VERGE.add(self, public_rows, paint, plants, lanes, spots, pacer)
	var geo: Array = street[0]
	_mesh(host, "Metro sidewalks and shoulders", geo[0], geo[1], geo[2], geo[3], VERGE.surface(), true)
	var fittings:Array=street[1].filter(func(row:Array)->bool:
		var q:Vector3=(row[0] as Transform3D).origin
		return not _art_reserved(Vector2(q.x,q.z)) and not _roadside_reserved(Vector2(q.x,q.z)) and not FORGE_SITES.CAMPUS.PAD.has_point(Vector2(q.x,q.z)))
	var fixtures: = B.build(host, fittings, "Metro planted verges and fixtures")
	if fixtures != null: fixtures.visibility_range_end = 385.0
	host.set_meta("street_detail", street[2])
	B.build(host, paint, "Metro lanes")
	B.build(host, hardware, "Bridge barriers", false, "cast")

func _safe(p: Vector2, span: Vector2) -> bool:
	if not P.in_metro(p) or P.extension(p) < 95.0 or SHORE.distance(p) < 18.0 or p.distance_to(TOWER) < 54.0:
		return false
	var probe: = Rect2(p - span * 0.5, span).grow(2.0)
	if SCENIC_SITES.reserves(probe): return false
	if BIOME.WESTWOOD.has_point(p) or BIOME.marsh_gap(p) < 38.0: return false
	if HOME.reserves(probe) or FORGE_SITES.reserves(probe) or _art_reserved_rect(probe): return false
	if probe.intersects(BIOME.HOMES_RESERVE) or BIOME.water_gap(p)<span.length()*.5+9.: return false
	for field:Rect2 in BIOME.FIELDS:
		if field.grow(5.).intersects(probe): return false
	if BIOME.desert(p)>.35 or (BIOME.COAST.has_point(p) and BIOME.coast_z(p.x)-p.y<180.): return false
	for park in P.TRAILER_PARKS:
		if probe.intersects(park.bounds): return false
	if DEST.blocked(p, span, destination_lanes): return false
	for site in landmark_cells.get(_key(p), []):
		if probe.intersects(site.rect): return false
	var gap: = clearance(p)
	var frontage: = 10.9 if P.district(p) == "TRINITY CENTER" else 5.8
	if gap < minf(span.x, span.y) * 0.68 + 4.0: return false
	for x: float in [ - 0.53, 0.53]:
		for z: float in [ - 0.53, 0.53]:
			var q: = p + Vector2(x, z) * span
			if clearance(q) < frontage or SHORE.distance(q) < 11.0: return false
	return true

func _roadfront(host:Node3D,k:Vector2i,bounds:Rect2,plants:Dictionary,spots:Array,pacer:BuildPacer=null)->Array:
	var protected:Array=[]
	for id:String in HOME.HOMES:
		protected.append(HOME.bounds(id))
	for row in FORGE_SITES.SITES:
		protected.append(row[0])
	for park:Dictionary in P.TRAILER_PARKS:
		protected.append(park.bounds.grow(9.))
	for site in landmarks:
		protected.append(site.rect)
	var layout:=ROAD_HOMES.plan(parcels.get(k,[]),bounds.grow(-5.9),land_source.drive_ground,clearance,_safe,protected,55.,20)
	var homes:Array=layout.homes
	var lanes:Array=layout.lanes
	var footprints:Array=homes.map(func(home:Dictionary):return home.rect)
	ROAD_HOMES.build(host,homes)
	host.set_meta("rural_footprints",footprints)
	if not homes.is_empty():
		var all_lanes:=lanes+destination_lanes+home_approaches
		var yard:Array=await YARDS.build(self,host,bounds,homes,all_lanes,footprints+protected,pacer)
		_mesh(host,"Neighborhood lawns",yard[0],yard[1],yard[2],yard[3],YARDS.material())
		host.set_meta("served_homes",homes)
		PROPS.frontage(spots,homes,footprints,bounds,land_source.drive_ground,clearance,lanes,false,false)
	return lanes

func _plots(host: Node3D, k: Vector2i, bounds: Rect2, trees: Dictionary, spots: Array = [], pacer: BuildPacer = null) -> Array:
	var district_type:=P.district(bounds.get_center())
	if district_type not in ["TRINITY CENTER","STOCKYARD FREIGHT","AVIATION COMMONS"]:
		return await _roadfront(host,k,bounds,trees,spots,pacer)
	var rng: = RandomNumberGenerator.new()
	rng.seed = 67231 + k.x * 2347 + k.y * 16597
	var facades: Array = []; var glass: Array = []; var trim: Array = []; var furniture: Array = []
	var collider: = StaticBody3D.new()
	host.add_child(collider)
	var lots: Array = []
	var footprints: Array = []
	var staged: Array = []

	var district: = P.district(bounds.get_center())
	var downtown: = district == "TRINITY CENTER"
	var freight: = district in ["STOCKYARD FREIGHT", "AVIATION COMMONS"]
	var residential: = not downtown and not freight
	var count: = 6 if not downtown else 5
	for j in count:
		for i in count:
			if pacer != null and pacer.due(): await pacer.next_slice
			var loc: = bounds.position + (Vector2(i + 0.5, j + 0.5) + Vector2(rng.randf_range( - 0.16, 0.16), rng.randf_range( - 0.16, 0.16))) * P.TILE / float(count)
			var distance: = clearance(loc)
			if distance > 28.0 and not downtown and rng.randf() > (0.52 if parcels.has(k) else 0.18): continue
			var span: = Vector2(rng.randf_range(11.0, 19.0), rng.randf_range(9.0, 17.0))
			if downtown: span = Vector2(rng.randf_range(20.0, 35.0), rng.randf_range(18.0, 31.0))
			elif freight: span = Vector2(rng.randf_range(18.0, 28.0), rng.randf_range(13.0, 25.0))
			if not _safe(loc, span):
				continue
			var elevation: float = land_source.ground_y(loc)
			var at: = Vector3(loc.x, elevation, loc.y)
			if not downtown and not freight and rng.randf() < 0.49:
				var t: = rng.randf_range(0.72, 1.48)
				trees.oak_full.append([Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * t), at), Color("#e1dfbb")])
				continue
			var height: = rng.randf_range(3.8, 7.5)
			if freight: height = rng.randf_range(6.0, 14.0)
			if downtown: height = rng.randf_range(25.0, 102.0) * lerpf(1.0, 0.61, smoothstep(70.0, 620.0, loc.distance_to(TOWER)))
			var tone: = Color("#b6a68d").lerp(Color("#77847d"), rng.randf())
			var footprint: = Rect2(loc - span * 0.5, span)
			footprints.append(footprint)
			lots.append({"p": loc, "rect": footprint, "front": Vector2(0, -1.0) if not freight else Vector2(0, 1.0)})
			var crown: = rng.randf_range(2.9, 13.9) if downtown else 0.0
			staged.append([at, span, height, tone, i, j, loc, crown])
	var reserved: = footprints.duplicate()
	for site in landmark_cells.get(k, []):
		reserved.append(site.rect)
	for id: String in HOME.HOMES:
		var housing: = HOME.bounds(id)
		if housing.intersects(bounds): reserved.append(housing)
	var lanes: Array = []
	if not downtown and parcels.has(k):
		lanes = ACCESS.select(lots, parcels[k], bounds.grow(-4.7), land_source.drive_ground, clearance, reserved, destination_lanes)
	var served: = {}
	for lane in lanes: served[lane.site] = true
	var retained: Array = []
	footprints = []
	for index in staged.size():
		if pacer != null and pacer.due(): await pacer.next_slice
		var item: Array = staged[index]
		var loc: Vector2 = item[6]

		if residential and not served.has(loc): continue
		var at: Vector3 = item[0]
		var span: Vector2 = item[1]
		var height: float = item[2]
		var tone: Color = item[3]
		var i: int = item[4]
		var j: int = item[5]
		var size: = Vector3(span.x, height, span.y)
		var lot: Dictionary = lots[index]
		retained.append(lot)
		footprints.append(lot.rect)
		B.add(facades, at + Vector3.UP * height * 0.5, size, tone)
		B.solid(collider, at + Vector3.UP * height * 0.5, size)
		B.add(facades, at + Vector3.UP * (height + 0.27), Vector3(span.x + 0.49, 0.55, span.y + 0.45), tone.darkened(0.32))
		DRESS.ordinary(at, span, height, district, k.x * 73 + k.y * 169 + i * 15 + j * 21, tone, facades, glass, furniture)
		if downtown:
			var crown: float = item[7]
			B.add(facades, at + Vector3.UP * (height + crown * 0.5), Vector3(span.x * 0.61, crown, span.y * 0.69), tone.darkened(0.17))
			var typ: = posmod(k.x * 3 + k.y * 7 + i * 7 + j * 11, 4)
			var tiers: = 3 if typ % 2 == 0 else 2
			var cols: = 5 if typ == 1 else (3 if typ == 3 else 4)
			var glass_tone: Color = [Color("#486b79"), Color("#526f80"), Color("#405967"), Color("#5a7171")][typ]
			for face: float in [-1.0, 1.0]:
				for tier in tiers:
					var step: = height * 0.78 / float(tiers)
					var y: = height * 0.155 + (tier + 0.5) * step
					for col in cols:
						var u: float = (col + 0.5) / float(cols) - 0.5
						var w: float = 1.0 / float(cols) * (0.66 if typ % 2 == 0 else 0.81)
						B.add(glass, at + Vector3(u * span.x * 0.83, y, face * (span.y * 0.5 + 0.065)), Vector3(span.x * w, step - 0.65, 0.17), glass_tone)
						B.add(glass, at + Vector3(face * (span.x * 0.5 + 0.065), y, u * span.y * 0.83), Vector3(0.17, step - 0.65, span.y * w), glass_tone.darkened(0.12))

				for bay in 3:
					var u: float = (bay - 1) * 0.293
					var ground_glass: = glass_tone.darkened(0.29)
					B.add(glass, at + Vector3(u * span.x, 2.21, face * (span.y * 0.5 + 0.25)), Vector3(span.x * 0.235, 3.4, 0.17), ground_glass)
					B.add(glass, at + Vector3(face * (span.x * 0.5 + 0.25), 2.21, u * span.y), Vector3(0.17, 3.4, span.y * 0.235), ground_glass)
				B.add(furniture, at + Vector3(0, 4.36, face * (span.y * 0.5 + 0.6)), Vector3(span.x * 0.89, 0.32, 1.17), tone.darkened(0.33))
				B.add(furniture, at + Vector3(face * (span.x * 0.5 + 0.6), 4.36, 0), Vector3(1.17, 0.32, span.y * 0.89), tone.darkened(0.33))
			B.add(facades, at + Vector3.UP * 5.15, Vector3(span.x + 0.43, 0.49, span.y + 0.43), tone.darkened(0.31))
		else:
			var roof: = Basis(Vector3.RIGHT, - 0.2 if (i + j) % 2 == 0 else 0.17)
			B.add(facades, at + Vector3.UP * (height + 0.61), Vector3(span.x * 0.77, 1.05, span.y * 0.69), tone.darkened(0.18), roof)
			for j2: float in [ - 0.32, 0.0, 0.32]:
				B.add(glass, at + Vector3(j2 * span.x, 2.29, - span.y * 0.508), Vector3(span.x * 0.19, 1.41, 0.18), Color("#475a5a"))
			if freight:
				B.add(trim, at + Vector3(0, 2.21, span.y * 0.515), Vector3(span.x * 0.76, 4.3, 0.24), Color("#696b58"))
	if bounds.has_point(TOWER):
		_observation(host, facades, glass, collider)
	if collider.get_child_count() == 0:
		collider.queue_free()
	B.build(host, facades, "Metro shells", false, "cast" if downtown else "masonry")
	B.build(host, glass, "Metro opaque glazing", false, "architectural_glass")
	B.build(host, trim, "Freight doors", false, "metal")
	var close: = B.build(host, furniture, "Street-level reveals and furnishings", false, "cast")
	if close != null:
		close.visibility_range_end = 365.0
		close.visibility_range_end_margin = 35.0
	host.set_meta("rural_footprints", footprints)
	PROPS.frontage(spots, retained, footprints, bounds, land_source.drive_ground, clearance, lanes, freight, downtown)
	if residential and not retained.is_empty():
		var all_paths: = lanes + destination_lanes + home_approaches
		var yard: Array = await YARDS.build(self, host, bounds, retained, all_paths, reserved, pacer)
		_mesh(host, "Neighborhood lawns", yard[0], yard[1], yard[2], yard[3], YARDS.material())
		host.set_meta("served_homes", retained)
	if not lanes.is_empty():
		trees.oak_full = trees.oak_full.filter( func(tree: Array) -> bool:
			var q: Vector3 = tree[0].origin
			return ACCESS.nearest(Vector2(q.x, q.z), lanes) > 5.2)
	return lanes

func _observation(host: Node3D, facades: Array, glass: Array, collision: StaticBody3D) -> void :
	var h: float = land_source.ground_y(TOWER)
	var o: = Vector3(TOWER.x, h, TOWER.y)
	B.add(facades, o + Vector3.UP * 4.0, Vector3(25.0, 8.0, 22.0), Color("#c2b59b"))
	B.add(facades, o + Vector3.UP * 37.0, Vector3(8.1, 74.0, 8.1), Color("#bdaf92"))
	B.add(facades, o + Vector3.UP * 68.0, Vector3(16.0, 2.0, 16.0), Color("#d8c4a1"))
	B.add(glass, o + Vector3.UP * 70.0, Vector3(18.4, 4.0, 18.4), Color("#4d6b70"))
	B.solid(collision, o + Vector3.UP * 39.0, Vector3(8.2, 78.0, 8.2))
	B.solid(collision, o + Vector3.UP * 4.0, Vector3(25.0, 8.0, 22.0))
	var sphere: = SphereMesh.new()
	sphere.radius = 10.8
	sphere.height = 17.2
	sphere.radial_segments = 16
	sphere.rings = 8
	var mat: = StandardMaterial3D.new()
	mat.albedo_color = Color("#7e937d")
	mat.metallic = 0.38
	mat.roughness = 0.36
	sphere.material = mat
	var crown: = MeshInstance3D.new()
	crown.mesh = sphere
	crown.position = o + Vector3.UP * 78.0
	crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(crown)
