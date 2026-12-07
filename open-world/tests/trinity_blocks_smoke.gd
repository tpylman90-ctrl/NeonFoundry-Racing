extends SceneTree
const SCENE := "res://scenes/garage/Walkthrough.tscn"
const FEED := preload("res://scripts/world/trinity_feed_cell.gd")
const BLOCK := preload("res://scripts/world/trinity_block_merge.gd")
const B := preload("res://scripts/world/city_batch.gd")
var failures := 0

func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if ok: return
	failures += 1
	push_error(message)

func touch(game: Node, button: Button) -> void:
	for pressed in [true,false]:
		var touch_event := InputEventScreenTouch.new()
		touch_event.position = button.get_global_rect().get_center()
		touch_event.index = 3
		touch_event.pressed = pressed
		game._input(touch_event)

func signatures(metro: Node) -> Dictionary:
	var out := {}
	for k: Vector2i in metro.residents:
		var row: Array = []
		for c: Node in metro.residents[k].find_children("*","CollisionShape3D",true,false):
			var shape := c as CollisionShape3D
			row.append([shape.transform,shape.shape.get_class(),shape.shape.size if shape.shape is BoxShape3D else null])
		out[k] = row
	return out

func payloads() -> Dictionary:
	var count := 0
	var triangles := 0
	var vertices := 0
	for x in range(FEED.FIRST_COL,FEED.LAST_COL+1):
		for z in range(FEED.FIRST_ROW,FEED.LAST_ROW+1):
			var k := Vector2i(x,z)
			var res := ResourceLoader.load(FEED.path_for(k))
			check(res is FEED and res.valid_for(k),"Invalid block recipe")
			if not res is FEED or res.merged_block.is_empty(): continue
			var info: Dictionary = res.merged_block
			var node := BLOCK.mount(info)
			check(node != null,"Failed to mount merged block")
			if node == null: continue
			var mesh: ArrayMesh = node.mesh
			var originals: Array = res.pages.filter(BLOCK.replaces)
			check(mesh.get_surface_count()==originals.size() and originals.size()==2,"Shell and glass surfaces changed")
			var source: Array = BoxMesh.new().get_mesh_arrays()
			var unit_v: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
			for i in mesh.get_surface_count():
				var page: Dictionary = originals[i]
				var raw: PackedFloat32Array = page.buffer
				var arrays: Array = mesh.surface_get_arrays(i)
				check(arrays[Mesh.ARRAY_VERTEX].size()==unit_v.size()*int(raw.size()/16.0),"Merged vertex count differs")
				check(mesh.surface_get_material(i)==B.material_for(page.material),"Live shared material did not match")
				var basis := Basis(Vector3(raw[0],raw[4],raw[8]),Vector3(raw[1],raw[5],raw[9]),Vector3(raw[2],raw[6],raw[10]))
				var pos: Vector3 = page.transform*(basis*unit_v[0]+Vector3(raw[3],raw[7],raw[11]))
				check(pos.distance_to(arrays[Mesh.ARRAY_VERTEX][0]+node.position)<.002,"Merged first vertex shifted")
				var actual: Color = arrays[Mesh.ARRAY_COLOR][0]
				check(absf(actual.r-raw[12])+absf(actual.g-raw[13])+absf(actual.b-raw[14])<.014,"Merged color differs")
				triangles+=int(arrays[Mesh.ARRAY_INDEX].size()/3.0)
				vertices+=arrays[Mesh.ARRAY_VERTEX].size()
			node.free()
			count+=1
	return {"blocks":count,"triangles":triangles,"vertices":vertices}

func run() -> void:
	root.size = Vector2i(1280,720)
	set_meta("nfr_graphics_test","free_drive_exotic")
	change_scene_to_file(SCENE)
	await process_frame
	await process_frame
	var game := current_scene
	if not is_instance_valid(game):
		check(false,"Free Drive did not start");quit(1);return
	game.set_physics_process(false)
	game.set_process(false)
	var metro: Node = game.world.region.metro
	metro.set_depot_staged(true,true,true)
	game._update_depot_stream_button()
	game._toggle_shadow_range()
	game._toggle_detail_ranges()
	var baseline := {}
	var runs: Array = []
	var end_z := 0.0
	for merged: bool in [false,true]:
		if merged: touch(game,game.block_button)
		game.feed_next_direction=1
		touch(game,game.feed_route_button)
		for j in 150:
			if not game.route_reset_active: break
			await process_frame
		check(current_scene==game and not game.route_reset_active and metro.lab_window_ready(),"Matched route reset failed")
		check(metro.merge_block_meshes==merged and metro.feed_enabled and game.near_shadow_range and metro.adaptive_detail,"A/B mode or settings invalid")
		var start_merge: int = metro.mounted_block_pages
		check(start_merge>0 if merged else start_merge==0,"Merged blocks were not seeded correctly")
		var shape := signatures(metro)
		if merged: check(shape==baseline,"Building merge changed initial collision shapes")
		else: baseline=shape
		game.throttle_finger=1
		var contact := 0
		var measured: Array[int] = []
		for j in 1600:
			await physics_frame
			OS.delay_msec(1)
			var before := Time.get_ticks_usec()
			game._physics_process(1.0/60.0)
			measured.append(Time.get_ticks_usec()-before)
			contact+=game.craft.get_slide_collision_count()
			if game.craft.position.z >= metro.FEED_ROUTE_S: break
		check(contact==0 and game.craft.position.z>=metro.FEED_ROUTE_S,"Craft could not finish the drive")
		if merged:
			check(is_equal_approx(end_z,game.craft.position.z),"Merge changed route physics")
			check(metro.mounted_block_pages>start_merge,"No additional merged blocks streamed in")
		else: end_z=game.craft.position.z
		measured.sort()
		runs.append({"mode":"merged" if merged else "original","cpu_p99_us":measured[ceili(.99*measured.size())-1],
			"cpu_peak_us":measured[-1],"start_merged_blocks":start_merge,"total_merged_blocks":metro.mounted_block_pages,
			"baked_attach_count":metro.feed_hits,"contacts":contact})
	var inventory := payloads()
	check(inventory.blocks>0 and inventory.triangles>0,"Merged geometry was not generated")
	var data := {"pass":failures==0,"note":"Headless CPU only. Surfaces and triangles are not draw-call or FPS measurements.",
		"offline_inventory":inventory,"runs":runs}
	var path := OS.get_environment("NFR_BLOCKS_REPORT")
	if not path.is_empty():
		var out := FileAccess.open(path,FileAccess.WRITE)
		if out: out.store_string(JSON.stringify(data,"  ")+"\n")
	print("BLOCKS ",JSON.stringify(data))
	print("TRINITY_BLOCKS_SMOKE: ","PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
