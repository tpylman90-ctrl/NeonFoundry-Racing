extends SceneTree
const GARAGE := "res://scenes/garage/Walkthrough.tscn"
var failures := 0
var report: Array = []

func _initialize() -> void: run.call_deferred()

func check(ok: bool, message: String) -> void:
	if ok: return
	failures += 1
	push_error(message)

func snapshot(metro: Node) -> Dictionary:
	var tiles := {}
	for cell: Vector2i in metro.residents:
		var host: Node3D = metro.residents[cell]
		var children := []
		for node: Node in host.get_children():
			var preserve := Vector2.ZERO
			if node is GeometryInstance3D and not metro.ADAPTIVE_RANGES.has(String(node.name)):
				preserve = Vector2(node.visibility_range_end,node.visibility_range_end_margin)
			children.append([node.get_instance_id(),node.get_child_count(),preserve])
		tiles[cell] = [host.get_instance_id(),children]
	return {"tiles":tiles,"horizon":metro.horizon.duplicate(),"allocated":metro.allocated}

# Headless dummy rendering cannot supply real MultiMesh bounds. Tile centers
# are a coarse coverage estimate, not frustum/culling/draw/FPS evidence.
func scan(metro: Node, camera: Vector3) -> Dictionary:
	var counts := {}
	var definitely_outside := 0
	var stock_definitely_outside := 0
	for cell: Vector2i in metro.residents:
		var host: Node3D = metro.residents[cell]
		var tile_center := (Vector2(cell)+Vector2.ONE*0.5)*256.0
		var center := Vector3(tile_center.x,0,tile_center.y)
		for node: Node in host.get_children():
			if node is not GeometryInstance3D: continue
			var name_ := String(node.name)
			if not metro.ADAPTIVE_RANGES.has(name_): continue
			var item := node as GeometryInstance3D
			var actual := Vector2(item.visibility_range_end,item.visibility_range_end_margin)
			var stock: Vector2 = node.get_meta(metro.RANGE_META,actual)
			var endpoint: float = metro.ADAPTIVE_RANGES[name_][metro.detail_band] if metro.adaptive_detail else 0.0
			var expected := Vector2(endpoint,metro.ADAPTIVE_MARGIN) if endpoint > 0 else stock
			check(actual==expected,"Wrong %s range: expected %s, got %s" % [name_,expected,actual])
			var count := int(counts.get(name_,0))
			counts[name_] = count + 1
			var distance := camera.distance_to(center)
			if actual.x > 0.0 and distance > actual.x + actual.y: definitely_outside += 1
			if stock.x > 0.0 and distance > stock.x + stock.y: stock_definitely_outside += 1
	return {"eligible_batches":counts,"tile_center_estimates_beyond_range_plus_margin":definitely_outside,
		"same_tile_center_estimates_beyond_stock_range_plus_margin":stock_definitely_outside}

func fill(game: Node, z: float) -> void:
	var pos := Vector3(1050, 0, z)
	game.craft.position = pos + Vector3.UP * (game.world.elevation(pos) + 0.65)
	for i in 66:
		game.world.update_streaming(game.craft.position,Vector3(0,0,40))

func run() -> void:
	set_meta("nfr_graphics_test","free_drive_exotic")
	change_scene_to_file(GARAGE)
	await process_frame
	await process_frame
	var game := current_scene
	if not is_instance_valid(game):
		check(false,"Full Free Drive scene unavailable")
		quit(1)
		return
	game.set_physics_process(false)
	game.set_process(false)
	var metro: Node = game.world.region.metro
	fill(game,3064.0)
	check(metro.residents.size()==25 and metro.horizon.size()==24,"Trinity not loaded")
	var baseline := snapshot(metro)
	check(game.visibility_button.text=="Detail: Stock","Preview must start in stock mode")
	game.visibility_button.pressed.emit()
	check(game.visibility_button.text=="Detail: Adaptive" and metro.adaptive_detail,"Adaptive UI did not toggle")
	var samples := [[0.65,false,0], [12.0,true,0], [14.0,true,1], [11.0,true,1], [36.0,true,2],
		[33.0,true,2], [30.0,true,1], [80.0,true,2],[120.0,true,2],[9.0,true,0],[80.0,false,0]]
	for spec: Array in samples:
		var agl: float = spec[0]
		metro.update_detail_altitude(agl,spec[1])
		check(metro.detail_band==spec[2],"Wrong altitude hysteresis at %s: %s" % [agl,metro.detail_band])
		var pair := Vector3(1050,0,3064)
		var camera := pair + Vector3(0,game.world.elevation(pair)+agl+3.0,-9)
		var result := scan(metro, camera)
		report.append({"agl_m":agl,"airborne":spec[1],"band":metro.DETAIL_BAND_LABELS[metro.detail_band],"policy_check":result})
		check(baseline==snapshot(metro),"Detail policy changed residency, identity, geometry counts, or protected ranges")
		if agl==0.65 or agl==80.0 and spec[1]:
			check(result.tile_center_estimates_beyond_range_plus_margin > result.same_tile_center_estimates_beyond_stock_range_plus_margin,
				"No additional distance culling candidates in a target band")
	metro.update_detail_altitude(80.0,true)
	fill(game,3265.0)
	check(metro.allocated>baseline.allocated,"No new tiles for active policy")
	scan(metro,Vector3(1050,80,3265))
	var cache_hits: int = metro.near_cache.hits
	fill(game,3064.0)
	check(metro.near_cache.hits>cache_hits,"No cache reattachments")
	scan(metro,Vector3(1050,80,3064))
	game.visibility_button.pressed.emit()
	check(not metro.adaptive_detail and game.visibility_button.text=="Detail: Stock","Stock did not restore")
	scan(metro,Vector3(1050,80,3064))
	var path := OS.get_environment("NFR_ALTITUDE_REPORT")
	if not path.is_empty():
		var file := FileAccess.open(path, FileAccess.WRITE)
		check(file != null,"Report file failed")
		if file:
			file.store_string(JSON.stringify({"test":"altitude_detail_smoke","rendered_fps_measured":false,
				"distance_model_only":true,"pass":failures==0,"samples":report},"  ")+"\n")
	print("ALTITUDE_DETAIL_SMOKE: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
