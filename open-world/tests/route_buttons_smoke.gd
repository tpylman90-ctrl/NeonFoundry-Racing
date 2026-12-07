extends SceneTree
const GARAGE := "res://scenes/garage/Walkthrough.tscn"
var failures := 0

func _initialize() -> void: run.call_deferred()
func check(ok: bool, msg: String) -> void:
	if ok: return
	failures += 1
	push_error(msg)

func tap(game: Node, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 2
	event.position = at
	event.pressed = pressed
	game._input(event)

func run() -> void:
	root.size = Vector2i(1280,720)
	set_meta("nfr_graphics_test","free_drive_tuning")
	change_scene_to_file(GARAGE)
	await process_frame
	await process_frame
	var game := current_scene
	if not is_instance_valid(game):
		check(false,"Free Drive failed to start"); quit(1); return
	check(game.walk_controls.touch_mode,"Android-style touch controls were not selected")
	var intact := [game.get_instance_id(),game.world.get_instance_id(),game.craft.get_instance_id()]
	var metro: Node = game.world.region.metro
	metro.set_depot_staged(true,true,true)
	game._update_depot_stream_button()
	game._toggle_detail_ranges()
	game._toggle_shadow_range()
	game._set_look(true)
	for spec: Array in [[true,1,2585.0],[true,-1,3652.0],[false,1,3217.0],[false,-1,3439.0]]:
		var button: Button = game.feed_route_button if spec[0] else game.depot_button
		check(button.visible,"Missing route control")
		var where := button.get_global_rect().get_center()
		tap(game,where,true)
		tap(game,where,false)
		check(game.route_reset_active and game.route_reset_cover.visible,"Touch did not initiate reset")
		tap(game,where,true) # Must not advance the direction or queue another reset.
		tap(game,where,false)
		for frame in 150:
			if not is_instance_valid(game) or not game.route_reset_active: break
			await process_frame
		if not is_instance_valid(game):
			check(false,"Touch destroyed the drive scene"); quit(1); return
		check(current_scene==game and intact==[game.get_instance_id(),game.world.get_instance_id(),game.craft.get_instance_id()],"Existing driving world did not stay alive")
		check(not game.route_reset_active and not game.route_reset_cover.visible,"Route stuck in loading")
		check(absf(game.craft.position.x-1050.0)<.1 and absf(game.craft.position.z-float(spec[2]))<.1,"Wrong route position")
		check(game.craft.basis.z.z*float(spec[1])<-.99 and game.chase.current,"Wrong heading or camera")
		check(metro.lab_window_ready() and metro.residents.size()==25 and metro.horizon.size()==24,"Metro window not ready")
		check(metro.near_cache.entries.is_empty() and metro.horizon_cache.entries.is_empty(),"Old Metro cache survived the reset")
		check(metro.feed_enabled and metro.adaptive_detail and game.dusk_on and game.near_shadow_range,"Comparison settings changed")
		check(metro.feed_hits==0 and game.feed_route_result.is_empty() and game.feed_route_samples.is_empty(),"Route measurements were not reset")
		check(game.feed_route_direction==(int(spec[1]) if spec[0] else 0),"Wrong benchmark direction")
	print("ROUTE_BUTTONS_SMOKE: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
