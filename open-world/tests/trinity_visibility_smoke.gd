extends SceneTree
## Headless verifies actual full-game scene policies, not rendered FPS.
const GARAGE := "res://scenes/garage/Walkthrough.tscn"
const CASES := [Vector2(1050,2545),Vector2(1050,3064),Vector2(1050,3520)]
var failures := 0
var report: Array = []

func _initialize() -> void: _run.call_deferred()
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _capture(metro: Node, candidate: bool) -> Dictionary:
	var layout: Array = []
	var ranges: Dictionary = {}
	var geometry: int = 0
	var collars: int = 0
	for tile: Node3D in metro.residents.values():
		layout.append([tile.get_instance_id(), tile.get_child_count()])
		for child: Node in tile.get_children():
			if child is StaticBody3D: collars += child.get_child_count()
			if child is not GeometryInstance3D: continue
			geometry += 1
			var actual := Vector2(child.visibility_range_end,child.visibility_range_end_margin)
			if child.has_meta(metro.RANGE_META):
				var name_: String = child.name
				var baseline: Vector2 = child.get_meta(metro.RANGE_META)
				var expected: Vector2 = metro.DETAIL_RANGES[name_] if candidate else baseline
				check(actual == expected, "Wrong range for %s: %s != %s" % [name_,actual,expected])
				ranges[name_] = int(ranges.get(name_,0))+1
			else:
				check(not metro.DETAIL_RANGES.has(String(child.name)), "An eligible layer was not registered")
				if child.name in ["Metro shells","Metro opaque glazing","Metro lanes","Bridge barriers"]:
					check(actual == Vector2.ZERO,"A protected layer gained a range")
	var snapshot := {"resident":metro.residents.size(),"horizon":metro.horizon.size(),
		"built":metro.allocated,"direct_geometry":geometry,"collision_shapes":collars,"eligible_batches":ranges}
	return {"summary":snapshot,"layout":layout}

func _run() -> void:
	root.size = Vector2i(1280, 720)
	set_meta("nfr_graphics_test","free_drive_exotic")
	change_scene_to_file(GARAGE)
	await process_frame
	await process_frame
	var game := current_scene
	if game == null:
		push_error("Free Drive did not load")
		quit(1)
		return
	game.set_physics_process(false)
	check(game.exotic_free_drive and game.driving and game.visibility_button.visible,"Free Drive A/B toggle missing")
	check(not game.visibility_button.get_global_rect().intersects(game.sidewalk_button.get_global_rect()),"Detail and City Kit controls overlap")
	check(not game.visibility_button.get_global_rect().intersects(game.lift_pad.get_global_rect()),"Detail and Lift controls overlap")
	var metro: Node = game.world.region.metro
	var prior_built := -1
	for i in CASES.size():
		var p: Vector2 = CASES[i]
		var at := Vector3(p.x,0,p.y)
		game.craft.position = at + Vector3.UP * (game.world.elevation(at)+.65+(20.0 if i==2 else 0.0))
		game.craft.rotation.y = PI
		game._set_look(i==2)
		metro.set_detail_ranges(i!=0)
		for j in 62: game.world.update_streaming(game.craft.position,Vector3(0,0,45))
		await process_frame
		check(metro.allocated > prior_built or i>0,"No Metro build at spawn")
		prior_built=metro.allocated
		if i!=0:
			var active_candidate := _capture(metro, true)
			check(active_candidate.summary.eligible_batches.size()>=2,"Moving did not retain active distance policy")
			game.visibility_button.pressed.emit()
		check(not metro.detail_ranges_enabled and game.visibility_button.text=="Detail: Stock","Stock state missing")
		var baseline := _capture(metro,false)
		check(baseline.summary.eligible_batches.size()>=2,"No relevant detail on route")
		var keys: Array = metro.residents.keys()
		var sun := game.get_node("Sun") as DirectionalLight3D
		var saved_shadow := sun.directional_shadow_max_distance
		game.visibility_button.pressed.emit()
		check(metro.detail_ranges_enabled and game.visibility_button.text=="Detail: Ranged","Candidate toggle state missing")
		var candidate := _capture(metro,true)
		check(baseline == candidate and metro.residents.keys()==keys,"Mode changed geometry identity, residency, or collision")
		check(game.dusk_on == (i==2) and sun.directional_shadow_max_distance==saved_shadow,"Mode changed lighting")
		game.visibility_button.pressed.emit()
		check(_capture(metro,false)==baseline,"Stock could not be restored")
		report.append({"position_xz":[p.x,p.y],"mode":"dusk_air" if i==2 else "day_ground",
			"invariants":baseline.summary,"visibility_ranges":metro.DETAIL_RANGES.keys()})
	var summary := {"test":"trinity_visibility_smoke","execution":"headless_policy_only","fps_measured":false,
		"pass":failures==0,"failures":failures,"positions":report}
	var out_path := OS.get_environment("NFR_VIS_REPORT")
	if not out_path.is_empty():
		var out := FileAccess.open(out_path,FileAccess.WRITE)
		check(out != null, "Could not write report")
		if out: out.store_string(JSON.stringify(summary,"  ")+"\n")
	print("TRINITY_VISIBILITY ",JSON.stringify(summary))
	print("TRINITY_VISIBILITY_SMOKE: ","PASS" if failures==0 else "FAIL")
	quit(1 if failures>0 else 0)
