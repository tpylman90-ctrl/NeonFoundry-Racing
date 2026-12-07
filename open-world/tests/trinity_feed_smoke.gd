extends SceneTree
const GARAGE := "res://scenes/garage/Walkthrough.tscn"
const CELL := preload("res://scripts/world/trinity_feed_cell.gd")
const CODEC := preload("res://scripts/world/trinity_feed_codec.gd")
const BATCH := preload("res://scripts/world/city_batch.gd")
const X := 1050.0
const NORTH_START := 2585.0
const SOUTH_START := 3652.0
const DT := 1.0/60.0
var failures := 0

func _initialize() -> void: run.call_deferred()

func check(ok: bool,message: String) -> void:
	if ok: return
	failures += 1
	push_error(message)

func percentile(samples: Array[int], p: float) -> int:
	return samples[clampi(ceili(samples.size()*p)-1,0,samples.size()-1)]

func signature(node: Node) -> Array:
	var common: Array = [node.get_class(),(node as Node3D).transform if node is Node3D else null]
	if node is MeshInstance3D and node.mesh is ArrayMesh:
		for i in node.mesh.get_surface_count():
			common.append(hash(var_to_bytes(node.mesh.surface_get_arrays(i))))
	elif node is MultiMeshInstance3D:
		common.append(hash(node.get_meta(BATCH.FEED_BUFFER,PackedFloat32Array())))
		common.append(node.get_meta(BATCH.FEED_MATERIAL,""))
		common.append(node.visibility_range_end)
	elif node is CollisionShape3D:
		common.append(node.shape.size if node.shape is BoxShape3D else node.shape.get_class())
	for child in node.get_children(): common.append(signature(child))
	return common

func compare_payload(metro: Node, k: Vector2i) -> void:
	var recipe := ResourceLoader.load(CELL.path_for(k))
	check(recipe is CELL and recipe.valid_for(k),"Missing or invalid recipe %s" % k)
	if recipe == null: return
	var host := Node3D.new()
	host.name = "Metro tile %s" % k
	var state := {"plants":{"oak_full":[]},"lanes":[],"fixtures":[]}
	BATCH.capture_feed_buffers = true
	await metro._build_part(host,k,state,1)
	await metro._build_part(host,k,state,2)
	BATCH.capture_feed_buffers = false
	check(state==recipe.plan,"Baked planner state differs at %s" % k)
	var originals: Array[Node] = []
	for node in host.get_children():
		if not node.is_queued_for_deletion(): originals.append(node)
	check(originals.size()==recipe.pages.size(),"Page count differs at %s" % k)
	for i in mini(originals.size(),recipe.pages.size()):
		check(CODEC.encode(originals[i])==recipe.pages[i],"Geometry/buffer/collision mismatch: %s %s" % [k, originals[i].name])
		var baked: Node = CODEC.mount(recipe.pages[i])
		check(baked != null,"Page replay failed")
		if baked == null: continue
		if baked is MultiMeshInstance3D:
			check(baked.multimesh != null and baked.multimesh.instance_count==originals[i].multimesh.instance_count,
				"Baked instance count mismatch")
		else:
			check(signature(baked)==signature(originals[i]),"Replayed mesh or shape content differs")
		baked.free()
	host.free()

func run() -> void:
	var reports := []
	for direction: int in [1,-1]:
		var original_end := Vector3.ZERO
		for baked: bool in [false,true]:
			set_meta("nfr_graphics_test","free_drive_tuning")
			set_meta("nfr_depot_restart",{"direction":direction,"staged":true,"sliced":true,"baked":baked,
				"adaptive":true,"near_shadow":true,"night":false,"route":true})
			change_scene_to_file(GARAGE)
			await process_frame
			await process_frame
			var game := current_scene
			if not is_instance_valid(game): check(false,"Free Drive could not load"); quit(1); return
			game.set_physics_process(false)
			game.set_process(false)
			var metro: Node = game.world.region.metro
			check(game.feed_route_button.visible and not game.feed_route_button.get_global_rect().intersects(game.look_button.get_global_rect()),"Route control missing or overlaps")
			check(metro.feed_enabled==baked and metro.depot_sliced and metro.adaptive_detail and game.near_shadow_range,"Route did not carry matched settings")
			var start_z: float = NORTH_START if direction==1 else SOUTH_START
			check(is_equal_approx(game.craft.position.z,start_z),"Route starts in wrong location")
			for j in 63:
				game.world.update_streaming(game.craft.position,Vector3.ZERO)
				await physics_frame
			var records := []
			var timings: Array[int] = []
			var hits := 0
			var cold := 0
			var contact := 0
			var final_z: float = SOUTH_START if direction==1 else NORTH_START
			game.throttle_finger = 1
			for j in 1790:
				await physics_frame
				# Simulated headless ticks otherwise outrun the real resource worker.
				OS.delay_msec(1)
				var before: int = metro.allocated
				var begin := Time.get_ticks_usec()
				game._physics_process(DT)
				var dur := Time.get_ticks_usec()-begin
				var p: Vector3 = game.craft.position
				var delta: int = metro.allocated-before
				timings.append(dur)
				if delta>0 or hits!=metro.feed_hits or dur>=16000:
					records.append([p.z,dur,delta,metro.feed_hits])
				hits = metro.feed_hits
				cold += delta
				contact += game.craft.get_slide_collision_count()
				check(metro.residents.has(metro._key(Vector2(p.x,p.z))),"Craft road cell was not resident")
				if (p.z-final_z)*direction >= 0:
					break
			timings.sort()
			check((game.craft.position.z-final_z)*direction>=0 and contact==0,"Route incomplete or hit a collision")
			if baked:
				check(is_equal_approx(game.craft.position.y,original_end.y) and is_equal_approx(game.craft.position.z,original_end.z),"Ride geometry changed compared with Sliced")
				check(hits>=10 and metro.feed_pages>0,"Baked did not feed multiple boundaries")
			else:
				original_end=game.craft.position
			reports.append({"mode":"baked" if baked else "sliced","direction":direction,"route_ticks":timings.size(),
				"headless_cpu_p99_us":percentile(timings,.99),"headless_cpu_max_us":timings[-1],
				"ticks_ge_16ms":timings.filter(func(us:int)->bool:return us>=16000).size(),
				"cold_builds":cold,"baked_attaches":hits,"baked_pages_instantiated":metro.feed_pages,
				"fallbacks":metro.feed_fallbacks,"contacts":contact,
				"events_z_us_cold_baked":records})
	var metro: Node = current_scene.world.region.metro
	for k in [Vector2i(4,10),Vector2i(5,12),Vector2i(6,15),Vector2i(4,16)]:
		await compare_payload(metro,k)
	var result := {"pass":failures==0,"test":"trinity_feed_smoke","scope":"headless script CPU; not Android frame or GPU timings",
		"payload_sample_count":4,"passes":reports}
	var output := OS.get_environment("NFR_FEED_REPORT")
	if not output.is_empty():
		var file := FileAccess.open(output,FileAccess.WRITE)
		check(file != null,"Report could not be written")
		if file: file.store_string(JSON.stringify(result,"  ")+"\n")
	for row: Dictionary in reports:
		var concise := row.duplicate(); concise.erase("events_z_us_cold_baked")
		print("FEED ROUTE: ",JSON.stringify(concise))
	print("TRINITY_FEED_SMOKE: ","PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
