extends "res://tests/country_world_drive_smoke.gd"
const FORGE_ROUTES:=["FORGE Factory Service Road","FORGE Visitor Court","FORGE Freight Loop","FORGE Pilot Access"]
func run()->void:
	root.size=Vector2i(1280,720)
	OS.set_environment("FOUNDRY_SAVE_PATH","user://forge-campus-test-%d.cfg"%Time.get_ticks_usec())
	set_meta("nfr_graphics_test","country_tour")
	change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
	await process_frame
	await process_frame
	var game:=current_scene
	if not game.country_tour or not game.driving:
		push_error("Test cannot start the Android touch career tour")
		quit(1)
		return
	var button:Vector2=game.throttle_pad.get_global_rect().get_center()
	for route:String in FORGE_ROUTES:
		var line:=P.path(route,true)
		await drive(game,button,line,route,11.)
	print("FORGE_CAMPUS_DRIVE: ","FAIL" if failed else "PASS")
	quit(int(failed))
