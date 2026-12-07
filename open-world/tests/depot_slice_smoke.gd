extends SceneTree
const GARAGE := "res://scenes/garage/Walkthrough.tscn"
const DEPOT := 3328.0
const X := 1050.0
const DT := 1.0 / 60.0
func wait_route(game: Node) -> void:
	for i in 150:
		if not is_instance_valid(game) or not game.route_reset_active: return
		await process_frame

var failures := 0

func _initialize() -> void: run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func tile_signature(metro: Node) -> Dictionary:
	var result := {}
	for key: Vector2i in metro.residents:
		var tile: Node3D = metro.residents[key]
		var geometry: Array = []
		var collide := 0
		for node: Node in tile.find_children("*", "", true, false):
			if node is CollisionShape3D: collide += 1
			if node is MultiMeshInstance3D:
				geometry.append([str(node.get_class()) if String(node.name).begins_with('@') else str(node.name), node.multimesh.instance_count, str(node.multimesh.get_aabb())])
			elif node is MeshInstance3D and node.mesh:
				geometry.append([str(node.get_class()) if String(node.name).begins_with('@') else str(node.name), node.mesh.get_surface_count(), str(node.mesh.get_aabb())])
		result[str(key)] = [geometry, collide]
	return result

func run() -> void:
	var reports: Array = []
	for direction: int in [1, -1]:
		var baseline := {}
		var stock_cold := 0
		for sliced: bool in [false, true]:
			set_meta("nfr_graphics_test", "free_drive_tuning")
			change_scene_to_file(GARAGE)
			await process_frame
			await process_frame
			var game := current_scene
			if not is_instance_valid(game) or not game.exotic_free_drive:
				check(false,"Free Drive launch failed")
				quit(1)
				return
			check(game.depot_button.visible and game.stream_button.visible, "Depot controls missing")
			for control: Control in [game.visibility_button, game.sidewalk_button, game.lift_pad, game.lower_pad, game.minimap]:
				check(not game.stream_button.get_global_rect().intersects(control.get_global_rect()), "Stream overlaps an existing control")
				check(not game.depot_button.get_global_rect().intersects(control.get_global_rect()), "Depot restart overlaps an existing control")
			game.set_physics_process(false)
			game.set_process(false)
			var metro: Node = game.world.region.metro
			metro.set_depot_staged(true,sliced)
			var at := Vector3(X,0,DEPOT-direction*111.0)
			game.craft.position = at + Vector3.UP * (game.world.elevation(at)+0.65)
			game.craft.rotation.y = PI if direction == 1 else 0.0
			game.craft.velocity = Vector3.ZERO
			game.speed = 0.0
			for j in 70:
				game.world.update_streaming(game.craft.position, Vector3.ZERO)
				await physics_frame
			var max_us := 0
			var crossing_us := 0
			var late_builds := 0
			var contacts := 0
			var samples: Array = []
			var peak_extra := 0
			game.throttle_finger = 1
			for j in 720:
				await physics_frame
				var before: Vector3 = game.craft.position
				var builds: int = metro.allocated
				var began := Time.get_ticks_usec()
				game._physics_process(DT)
				var us := Time.get_ticks_usec() - began
				var after: Vector3 = game.craft.position
				var offset := after.z - DEPOT
				check(metro.residents.has(metro._key(Vector2(after.x,after.z))),"Craft cell was not resident")
				contacts += game.craft.get_slide_collision_count()
				max_us = maxi(max_us, us)
				peak_extra = maxi(peak_extra,metro.depot_prepared.size()+int(not metro.depot_pending.is_empty()))
				if absf(offset) < 16:
					crossing_us = maxi(crossing_us,us)
					late_builds += metro.allocated - builds
				samples.append([snappedf(after.z,0.001),us,metro.allocated-builds,metro.depot_hits])
				if offset * direction > 46.0: break
			check((game.craft.position.z - DEPOT)*direction > 46.0,"Did not complete route")
			check(contacts==0,"Unexpected collision on route")
			check(peak_extra<=5,"Staging exceeded bounded tile reserve")
			var sig := tile_signature(metro)
			if sliced:
				check(metro.depot_hits==stock_cold,"Sliced failed to match staged prefetch coverage")
				check(late_builds==0,"Depot crossing still cold-built a near tile")
				if baseline != sig:
					for key in sig:
						if baseline.get(key) == sig[key]: continue
						var old: Array = baseline.get(key, [[],0])
						var current: Array = sig[key]
						print("SIGNATURE ",key," current=",current[0].size(),"/",current[1]," baseline=",old[0].size(),"/",old[1])
						for i in mini(old[0].size(), current[0].size()):
							if old[0][i] != current[0][i]:
								print("FIRST DIFFERENCE ",old[0][i]," != ",current[0][i])
								break
				check(baseline==sig,"Staging changed finishing tile geometry or collision shape counts")
				check(metro.depot_pending.is_empty() and metro.depot_prepared.is_empty(),"Staging leaked detached tiles")
			else:
				check(metro.depot_hits>0 and late_builds==0,"Staged baseline did not prefetch")
				baseline = sig
				stock_cold = metro.depot_hits
			reports.append({"direction":direction,"mode":"sliced" if sliced else "staged","max_tick_us":max_us,
				"crossing_max_tick_us":crossing_us,"crossing_cold_builds":late_builds,"collision_contacts":contacts,
				"staging_steps":metro.depot_stage_count,"max_single_stage_us":metro.depot_stage_max_us,
				"phase_peaks_us":metro.depot_phase_peak.duplicate(),"max_attach_us":metro.depot_attach_max_us,"prefetched_attaches":metro.depot_hits,"peak_extra_tiles":peak_extra,
				"samples_z_tick_us_cold_builds_prefetch_hits":samples})
	var session := current_scene
	session._update_depot_stream_button() # The fixture sets Metro mode directly.
	var sun := session.get_node("Sun") as DirectionalLight3D
	var stock_range := sun.directional_shadow_max_distance
	var original_shadow_mode := sun.directional_shadow_mode
	var original_shadow_enabled := sun.shadow_enabled
	var stream_metro: Node = session.world.region.metro
	check(session.shadow_button.visible and not session.shadow_button.get_global_rect().intersects(session.look_button.get_global_rect()),"Shadow UI overlaps Look")
	session.shadow_button.pressed.emit()
	check(sun.directional_shadow_max_distance==42.0 and session.shadow_button.text=="Shadows: Near" and stream_metro.depot_sliced,"Near shadow UI changed stream or used the wrong distance")
	session._set_look(true)
	check(sun.directional_shadow_max_distance==42.0,"Changing look lost the Near shadow range")
	session.shadow_button.pressed.emit()
	check(sun.directional_shadow_max_distance==stock_range and sun.directional_shadow_mode==original_shadow_mode and sun.shadow_enabled==original_shadow_enabled,"Stock shadows did not restore")
	# Start fresh so stock residency and the previous sweep's cache cannot
	# satisfy every incoming tile before the cancellation test.
	session.shadow_button.pressed.emit()
	session.depot_button.pressed.emit()
	await wait_route(session)
	check(current_scene==session and not session.route_reset_active,"Depot must finish without replacing the driving scene")
	session = current_scene
	if not is_instance_valid(session):
		check(false,"Depot restart failed")
		quit(1)
		return
	session.set_physics_process(false)
	session.set_process(false)
	stream_metro = session.world.region.metro
	check(stream_metro.depot_sliced and session.stream_button.text=="Stream: Sliced" and session.near_shadow_range,"Depot restart lost comparison settings")
	var cancel_pos := Vector2(X,DEPOT-70.0)
	for j in 65: stream_metro.stream(cancel_pos,cancel_pos)
	var made_partial := false
	for j in 15:
		stream_metro._prefetch_depot(cancel_pos,cancel_pos+Vector2(0,40))
		if is_instance_valid(stream_metro.depot_pacer):
			made_partial = true
			break
	check(made_partial,"No partial build existed for cancellation")
	stream_metro._prefetch_depot(cancel_pos,cancel_pos+Vector2(30,0))
	check(stream_metro.depot_pacer==null and stream_metro.depot_pending.is_empty() and stream_metro.depot_prepared.is_empty(),"Turning did not cancel detached work")
	var local: int = stream_metro.residents.size()
	stream_metro.set_depot_staged(false)
	check(stream_metro.residents.size()==local,"Cancelling changed attached tile residency")
	var path := OS.get_environment("NFR_SLICE_REPORT")
	if not path.is_empty():
		var out := FileAccess.open(path, FileAccess.WRITE)
		check(out != null,"Could not write output")
		if out: out.store_string(JSON.stringify({"test":"depot_slice_smoke","cpu_headless_only":true,"passes":reports},"  "))
	for row: Dictionary in reports:
		row.erase("samples_z_tick_us_cold_builds_prefetch_hits")
		print("DEPOT: ",JSON.stringify(row))
	print("DEPOT_SLICE_SMOKE: ", "PASS" if failures == 0 else "FAIL")
	quit(int(failures>0))
