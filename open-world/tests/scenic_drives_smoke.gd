extends "res://tests/country_world_drive_smoke.gd"

func run()->void:
	root.size=Vector2i(1280,720)
	set_meta("nfr_graphics_test","sunbreak_coast")
	change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
	await process_frame
	await process_frame
	var game:=current_scene
	check_tour(game)
	var button:Vector2=game.throttle_pad.get_global_rect().get_center()
	for route in ["Sunbreak Coast Road","Glasswater Lake Road","Red Dune Scenic Loop"]:
		await drive(game,button,P.path(route,true),route,22.)
	print("SCENIC_DRIVES_SMOKE: ","FAIL" if failed else "PASS")
	quit(int(failed))

func check_tour(game:Node)->void:
	if not game.driving or game.scenic_id!="sunbreak_coast" or game.craft.position.x<2300. or game.profile.craft!="axiom_x4":
		failed=true
		push_error("Scenic tour must start on the actual road with an isolated flight-capable craft.")
