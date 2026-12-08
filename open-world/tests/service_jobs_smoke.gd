extends SceneTree
const JOB := preload("res://scripts/market/service_jobs.gd")
const PROFILE := preload("res://scripts/market/progress.gd")
var failures:=0

func _initialize()->void: run.call_deferred()

func check(ok:bool,message:String)->void:
	if ok: return
	failures+=1
	push_error(message)

func tap(game:Node,button:Button)->void:
	for pressed:bool in [true,false]:
		var touch:=InputEventScreenTouch.new()
		touch.index=0
		touch.position=button.get_global_rect().get_center()
		touch.pressed=pressed
		game._input(touch)

func stage(game:Node,at:Vector2)->void:
	game.craft.position=game._career_position(at,.65)
	game.craft.velocity=Vector3.ZERO
	game.speed=0.
	for i in 40: await physics_frame

func run()->void:
	root.size=Vector2i(1280,720)
	set_meta("nfr_graphics_test","career")
	var path:="user://service-jobs-%d.cfg"%Time.get_ticks_usec()
	OS.set_environment("FOUNDRY_SAVE_PATH",path)
	change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
	await process_frame
	await process_frame
	var game:=current_scene
	if not game.service.bays.has(JOB.PICKUP) or not game.service.bays.has(JOB.DROPOFF):
		check(false,"Missing in-game service bays")
		quit(1)
		return
	# Start after the existing story prologue with a legitimately purchased craft.
	game.profile.salvage=8
	game.driving=true
	game._set_drive_ui(true)
	game.player.set_physics_process(false)
	game.player.get_node("Capsule").disabled=true
	var source:Vector2=game.service.bays[JOB.PICKUP].at
	var dest:Vector2=game.service.bays[JOB.DROPOFF].at
	await stage(game,source)
	check(game._market_target()=="service:brief","Racer should be offered work-craft requirements, not cargo")
	game._refresh_market_hud()
	tap(game,game.market_button)
	check(not game.service.carrying,"Non-service craft loaded cargo")
	check(game.profile.earn(500),"Failed to fund test purchase")
	var buy:Dictionary=game.profile.use_item("dock_runner",true)
	check(game.profile.craft=="dock_runner","Test utility purchase failed "+str(buy))
	game._refresh_market_hud()
	tap(game,game.market_button)
	check(game.service.carrying and game._active_gate()==dest,"Job did not load or target quarry")
	var balance:int=game.profile.balance
	game.service.apply("service:finish",source,game.profile)
	check(game.profile.balance==balance,"Wrong location could award credits")
	tap(game,game.action)
	await physics_frame
	check(not game.driving and game.scenic_park==JOB.PICKUP and game.service.carrying,"Park & Exit did not retain cargo")
	for i in 30: await physics_frame
	check(game.player.has_walking_support(),"Walking spawn is not supported by terrain")
	check(game.player.position.distance_to(game.craft.position)<2.65,"Cannot reach cockpit from exit position")
	tap(game,game.action)
	check(game.driving and game.scenic_park.is_empty(),"Cannot reboard at the scenic turnout")
	await stage(game,dest)
	check(game._market_target()=="service:finish","Missing unload action at Quarry Hills")
	game._refresh_market_hud()
	tap(game,game.market_button)
	check(not game.service.carrying and game.profile.balance==balance+JOB.PAY,"Expected one service reward")
	game._refresh_market_hud()
	tap(game,game.market_button)
	check(game.profile.balance==balance+JOB.PAY,"Reward can be collected twice")
	var saved:=PROFILE.new(path)
	check(saved.balance==balance+JOB.PAY,"Service payout did not persist")
	await stage(game,source)
	game._refresh_market_hud()
	tap(game,game.market_button)
	check(game.service.carrying,"Job is not repeatable")
	game._refresh_market_hud()
	tap(game,game.market_button)
	check(not game.service.carrying and game.profile.balance==balance+JOB.PAY,"Returning cargo paid or left active route")
	# The test loaner must also be able to get out and explore, but cannot work.
	set_meta("nfr_graphics_test","free_drive_exotic")
	change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
	await process_frame
	await process_frame
	game=current_scene
	check(game.exotic_free_drive,"Failed to start Exotic Free Drive")
	for title:String in game.service.bays:
		await stage(game,game.service.bays[title].at)
		check(game._market_target().is_empty(),"Exotic preview exposed service job controls")
		tap(game,game.action)
		for i in 33: await physics_frame
		check(not game.driving and game.player.has_walking_support(),title+" has no walkable pullout")
		tap(game,game.action)
		check(game.driving,title+" could not reboard Exotic craft")
	print("SERVICE_JOBS: ","PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
