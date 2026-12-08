extends "res://tests/country_world_drive_smoke.gd"

const TOWN := preload("res://scripts/world/townships.gd")

func run()->void:
	root.size=Vector2i(1280,720)
	set_meta("nfr_graphics_test","free_drive_exotic")
	change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
	await process_frame
	await process_frame
	var game:=current_scene
	if not game.exotic_free_drive or not game.driving:
		push_error("Touch Exotic Free Drive failed to launch")
		quit(1)
		return
	var found:=0
	var pedal:Vector2=game.throttle_pad.get_global_rect().get_center()
	for lane:Dictionary in game.world.region.metro.destination_lanes:
		if not TOWN.SITES.has(lane.name):continue
		await drive(game,pedal,lane.line,lane.name,11.)
		game.speed=0.
		game.craft.velocity=Vector3.ZERO
		await physics_frame
		game._interact()
		for i in 38: await physics_frame
		if game.driving or not game.player.has_walking_support():
			push_error("No walkable dismount at "+lane.name)
			failed=true
		else:
			var feet:Vector3=game.player.position
			game.walk_controls.movement=Vector2(1.,0.)
			for i in 30: await physics_frame
			game.walk_controls.movement=Vector2.ZERO
			if game.player.position.distance_squared_to(feet)<.12 or not game.player.has_walking_support():
				push_error("Dismount can't walk around "+lane.name)
				failed=true
			game.player.position=feet
			game._interact()
			if not game.driving:
				push_error("Reboarding failed at "+lane.name)
				failed=true
		found+=1
		if not game.driving:break
	print("TOWNSHIPS_DRIVE: ","PASS" if not failed and found==TOWN.SITES.size() else "FAIL")
	quit(int(failed or found!=TOWN.SITES.size()))
