extends "res://tests/country_world_drive_smoke.gd"
const STOPS := preload("res://scripts/world/roadside_districts.gd")

func run()->void:
	root.size=Vector2i(1280,720)
	OS.set_environment("FOUNDRY_SAVE_PATH","user://roadside-drive-%d.cfg"%Time.get_ticks_usec())
	set_meta("nfr_graphics_test","country_tour")
	change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
	await process_frame
	await process_frame
	var game:=current_scene
	if not game.country_tour or not game.driving:
		push_error("Could not start touch preview")
		quit(1)
		return
	var button:Vector2=game.throttle_pad.get_global_rect().get_center()
	var used:=0
	for lane:Dictionary in game.world.region.metro.destination_lanes:
		if not STOPS.STOPS.has(lane.name): continue
		await drive(game,button,lane.line,lane.name,11.)
		var reversed:PackedVector2Array=lane.line.duplicate()
		reversed.reverse()
		await drive(game,button,reversed,lane.name+" return",11.)
		used+=1
	print("ROADSIDE_DISTRICTS_DRIVE: ","PASS" if not failed and used==STOPS.STOPS.size() else "FAIL")
	quit(int(failed or used!=STOPS.STOPS.size()))
