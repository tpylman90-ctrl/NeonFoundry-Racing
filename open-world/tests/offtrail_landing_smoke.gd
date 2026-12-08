extends SceneTree
const DRIVE := "res://scenes/garage/Walkthrough.tscn"
const GEAR := preload("res://scripts/world/offtrail_gear.gd")
const CATALOG := preload("res://scripts/market/catalog.gd")
var bad := false

func _initialize() -> void: run.call_deferred()
func check(ok: bool, label: String) -> void:
	if not ok:
		bad = true
		push_error(label)
func cycle(n: int) -> void:
	for i in n: await physics_frame

func run() -> void:
	root.size=Vector2i(1280,720)
	OS.set_environment("FOUNDRY_SAVE_PATH","user://offtrail-never-written-%d.cfg"%Time.get_ticks_usec())
	set_meta("nfr_graphics_test","free_drive_dunbar")
	change_scene_to_file(DRIVE)
	await cycle(9)
	var game := current_scene
	check(game.profile.craft == "dunbar_fieldhand_c3" and game.driving and game.clean_free_drive, "Dunbar loaner did not open")
	check(CATALOG.ITEMS.dunbar_fieldhand_c3.price == 1540 and "dunbar_fieldhand_c3" in CATALOG.STOCK.craft,"Dunbar must be purchasable")
	check(GEAR.terrain_ok(PackedFloat32Array([0.,.1,.04,.12,.04])) and not GEAR.terrain_ok(PackedFloat32Array([0.,.41,.04,.12,.04])),"Uneven footprints are rejected")
	for id in ["dunbar_fieldhand_c3","b2_terrain"]:
		game.profile.craft=id
		game._apply_craft()
		check(game.gear.ready and game.lower_pad.text == "↓ Land", "Missing Land control or landing rig on "+id)
		await cycle(2)
		var p := Vector3(1050,0,2545)
		var found := false
		for dx in [-18.,18.,-26.,26.,-35.,35.]:
			for dz in [16.,-16.,39.,-34.]:
				p = Vector3(1050+dx,0,2545+dz)
				if game.world.region.on_road(Vector2(p.x,p.z),2.0): continue
				var h: float = game.world.elevation(p)
				game.craft.position=Vector3(p.x,h+.65,p.z)
				if not is_inf(game._offtrail_surface(h,h+.65)):
					found = true
					break
			if found: break
		check(found,"No dry off-road test surface")
		if not found: continue
		game.speed=0.0
		game.craft.velocity=Vector3.ZERO
		game.craft.position=Vector3(p.x,game.world.elevation(p)+.65,p.z)
		game.lift_finger=9
		await cycle(35)
		game.lift_finger=-1
		check(game.flight.airborne and game.craft.position.y>game.world.elevation(p)+.75,"Off-road takeoff failed " + id)
		game.lower_finger=8
		await cycle(3)
		game.lower_finger=-1
		var deployed := false
		for tick in 450:
			await physics_frame
			deployed = deployed or (game.gear.state == GEAR.SETTLE and game.gear.down > .15)
			if game.gear.state == GEAR.LANDED: break
		check(deployed and game.gear.state == GEAR.LANDED and not game.flight.airborne, "Landing sequence did not finish: " + id + " / " + game.gear.refusal)
		check(absf(game.craft.position.y-game.gear.seat_y)<.04 and absf(game.speed)<.05,"Landed height or speed unstable")
		if game.gear.state == GEAR.LANDED:
			var stop: Vector3=game.craft.position
			game._interact()
			await cycle(3)
			check(not game.driving and game.craft.position.distance_to(stop)<.03,"Exit teleported the landed craft")
			# Simulate a rendered terrain tile with no physics floor. The production
			# walker must remain supported without falling and getting teleported back.
			var mask: int = game.player.collision_mask
			game.player.collision_mask = 0
			var low := INF
			var high := -INF
			for tick in 145:
				await physics_frame
				var eye_y: float = game.player.get_node("Camera3D").global_position.y
				low = minf(low, eye_y)
				high = maxf(high, eye_y)
			print("Uncollided terrain camera span ", id, ": ", high-low)
			check(high-low < .09 and game.player.has_walking_support(),"On-foot view bounced or lacked support after dismount: "+id)
			game.player.collision_mask = mask
			game._interact()
			await cycle(3)
			check(game.driving and game.gear.state == GEAR.LANDED,"Boarding lost the landed state")
		game.lift_finger=9
		await cycle(97)
		game.lift_finger=-1
		check(game.flight.airborne and game.gear.down < .015,"Gear did not retract on lift: " + id)
	game.profile.craft="axiom_codex_helix"
	game._apply_craft()
	check(not game.gear.ready and game.lower_pad.text=="↓ Lower","Non-off-trail craft changed")
	print("OFFTRAIL LANDING ", "FAIL" if bad else "PASS")
	quit(int(bad))
