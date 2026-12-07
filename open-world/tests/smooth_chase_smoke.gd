extends SceneTree
const SCENE := "res://scenes/garage/Walkthrough.tscn"
const DT := 1.0/60.0
var failures := 0

func _initialize() -> void: run.call_deferred()
func check(ok: bool, msg: String) -> void:
	if ok: return
	failures += 1
	push_error(msg)

func touch(game: Node, button: Button) -> void:
	for pressed: bool in [true,false]:
		var e := InputEventScreenTouch.new()
		e.position=button.get_global_rect().get_center()
		e.index=5
		e.pressed=pressed
		game._input(e)

func run() -> void:
	root.size=Vector2i(1152,648)
	var baseline: Array = []
	var report: Array = []
	for use_smooth: bool in [false,true]:
		set_meta("nfr_graphics_test","free_drive_exotic")
		change_scene_to_file(SCENE)
		await process_frame
		await process_frame
		var game := current_scene
		if not is_instance_valid(game):
			check(false,"Free Drive failed to load");quit(1);return
		game.set_process(false)
		game.set_physics_process(false)
		check(game.chase.current and game.chase_mode_button.text=="Chase: Stock","Stock camera was not the default")
		check(game.smooth_chase==null,"Stock allocated the experimental camera")
		for ui: Control in [game.view,game.minimap,game.look_button,game.return_button]:
			check(not game.chase_mode_button.get_global_rect().intersects(ui.get_global_rect()),"Chase selector overlaps " + String(ui.name))
		if use_smooth:
			touch(game,game.chase_mode_button)
			check(game.smooth_chase.current and game.chase_mode_button.text=="Chase: Smooth","Touch did not activate Smooth Chase")
			check(game.smooth_chase.top_level and game.smooth_chase.get_parent()!=game.craft,"Smooth camera inherits vehicle transform")
			check(game.smooth_chase.fov==game.chase.fov and game.smooth_chase.far==game.chase.far and game.smooth_chase.cull_mask==game.chase.cull_mask,"Camera changed view settings")
		for j in 60: game.world.update_streaming(game.craft.position,Vector3.ZERO)
		await physics_frame
		game.throttle_finger=1
		game.lift_finger=2
		for j in 165:
			await physics_frame
			game._physics_process(DT)
		check(game.flight.airborne and game.speed>24.0,"Fixture never reached high-speed flight")
		game.lift_finger=-1
		game.touch_steer=0.95
		var samples := 0
		var peak_speed := 0.0
		var turn_rad := 0.0
		for j in 195:
			await physics_frame
			var heading: Vector3=game.craft.basis.z
			game._physics_process(DT)
			peak_speed=maxf(peak_speed,game.speed)
			turn_rad += heading.angle_to(game.craft.basis.z)
			var stat := [game.craft.transform,game.craft.velocity,game.speed,game.flight.airborne]
			if not use_smooth: baseline.append(stat)
			else:
				check(baseline[j]==stat,"Smooth camera changed the turn physics")
				var current: Transform3D=game.chase.global_transform
				var previous: Transform3D=game.chase_previous
				check(game.chase_latest.is_equal_approx(current),"Physics pose was not captured")
				if previous.origin.distance_to(current.origin)>.03:
					game._render_chase(.5)
					var midpoint: Transform3D=previous.interpolate_with(current,.5)
					check(game.smooth_chase.global_transform.is_equal_approx(midpoint),"Render pose is not the midpoint between ticks")
					samples+=1
		check(turn_rad>3.0,"The fixture did not make a tight turn")
		if use_smooth:
			check(samples>100,"Too few high-speed interpolation samples")
			game._switch_camera()
			check(game.cockpit.current,"Cockpit camera became unreachable")
			game._switch_camera()
			check(game.smooth_chase.current,"Chase preference was lost after cockpit")
			game.depot_button.pressed.emit()
			for j in 150:
				if not game.route_reset_active: break
				await process_frame
			check(not game.route_reset_active and game.smooth_chase.current,"Route reset lost selected chase")
			check(game.smooth_chase.global_transform.is_equal_approx(game.chase.global_transform),"Route reset left a stale chase pose")
			touch(game,game.chase_mode_button)
			check(game.chase.current and not game.smooth_chase_enabled,"Stock setting did not restore")
		report.append({"smooth":use_smooth,"top_speed_mps":peak_speed,"turn_radians":turn_rad,"validated_sample_pairs":samples})
	print("CHASE_COMPARE ",JSON.stringify(report))
	print("SMOOTH_CHASE_SMOKE: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
