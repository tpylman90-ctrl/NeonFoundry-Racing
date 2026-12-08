extends SceneTree

const PLAN = preload("res://scripts/world/metro_plan.gd")
const SITES = preload("res://scripts/world/forge_sites.gd")
const HOME = preload("res://scripts/housing/home_catalog.gd")
const PROFILE = preload("res://scripts/market/progress.gd")
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
		push_error(description)

func _run() -> void:
	var save = OS.get_environment("FOUNDRY_SAVE_PATH")
	if save.is_empty() or FileAccess.file_exists(save):
		push_error("Set FOUNDRY_SAVE_PATH to an unused test path.")
		quit(2)
		return
	set_meta("nfr_graphics_test", "career")
	change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
	for i in 40:
		await physics_frame
	var session = current_scene
	if session == null or session.get("career") != true or session.world == null or session.world.region == null:
		push_error("Career scene did not load.")
		quit(1)
		return
	var profile = session.profile
	var metro = session.world.region.metro
	check(absf(session.player.position.y - session._career_position(SITES.TRAILER, .9).y) < 1.0, "Trailer spawn settles on terrain")
	print("Trailer standing height: ", session.player.position.y, " (terrain ", session._career_position(SITES.TRAILER, 0).y, ")")
	var routes = [
		["Hollow Creek Lane", "West Colony Boulevard", Vector2(-4660, 2600)],
		["Hollow Creek Salvage Drive", "West Colony Boulevard", Vector2(-4660, 2478)],
		["FORGE Factory Service Road", "Stockyard Freightway", Vector2(-3730, 2240)],
		["FORGE Proving Access", "Outer Metro Loop", Vector2(-5020, 3900)],
		["FORGE Proving Loop", "FORGE Proving Access", Vector2(-4869, 3960)],
	]
	for connection in routes:
		var point: Vector2 = connection[2]
		var first = PLAN.path(connection[0], true)
		var second = PLAN.path(connection[1], true)
		check(first.has(point) and second.has(point), "Shared route junction: %s" % [connection])
		for side in [first, second]:
			var index = side.find(point)
			if index > 0:
				var previous = side[index - 1]
				var grade: float = absf(metro.land_source.drive_ground(point) - metro.land_source.drive_ground(previous)) / point.distance_to(previous)
				check(grade < .14, "Approach grade below 14 percent at %s" % point)
		check(metro.clearance(point) < -4, "Drivable asphalt at %s" % point)
	var park_lane = PLAN.path("Hollow Creek Lane", true)
	var opening = []
	for i in range(park_lane.size() - 1, -1, -1):
		opening.append(park_lane[i])
	opening.append_array([SITES.SALVAGE_TURN, Vector2(-4638, 2478)])
	var walk_distance = 0.0
	for waypoint in opening:
		var point = Vector2(session.player.position.x, session.player.position.z)
		walk_distance += point.distance_to(waypoint)
		var target = Vector2(waypoint)
		var arrived = false
		for frame in 2800:
			point = Vector2(session.player.position.x, session.player.position.z)
			if point.distance_to(target) < .57:
				arrived = true
				break
			var local = point.direction_to(target).rotated(session.player.rotation.y)
			session.walk_controls.movement = local
			await physics_frame
		if not arrived:
			check(false, "Opening road is walkable up to %s (at %s)" % [target, session.player.position])
			break
	session.walk_controls.movement = Vector2.ZERO
	print("Opening walk tested along %.0f meters of road" % walk_distance)
	check(profile.salvage == 0 and not profile.owns.has("forge07"), "Prototype starts unowned and disabled")
	for i in SITES.PARTS.size():
		var point: Vector2 = SITES.PARTS[i][0]
		session.player.position = session._career_position(point + Vector2(1.3, 0), .95)
		await physics_frame
		check(session._career_target() == "salvage:%d" % i, "Salvage part %d accessible" % i)
		session._market_action()
		check(bool(profile.salvage & (1 << i)), "Recovered part %d saved" % i)
	var checkpoint = PROFILE.new(save)
	check(checkpoint.salvage == 7, "Recovered parts survive reload")
	session.player.position = session._career_position(SITES.BENCH + Vector2(-1.2, 0), .95)
	session._market_action()
	check(profile.salvage == 8 and profile.craft == "forge07", "Workbench unlocks FORGE 07")
	var rebuilt := session.craft.get_node("StarterCraftVisual") as Node3D
	check(rebuilt.get_meta("forge_visual_revision","")=="native_r2" and rebuilt.find_child("Fairing_Mesh",true,false)!=null,"Restoring the story starter mounts native R2")
	session.player.position = session.craft.position + Vector3(-1.8, .22, 0)
	session._interact()
	check(session.driving, "Rebuilt starter boards normally")
	session.throttle_finger = 1
	for frame in 360:
		if session.craft.position.x < SITES.SALVAGE_TURN.x - 1.0:
			break
		await physics_frame
	session.throttle_finger = -1
	check(session.craft.position.x < SITES.SALVAGE_TURN.x - 1.0, "FORGE drives across the salvage turnout and main road")
	print("Starter drove from the bay to West Colony Boulevard at x=", session.craft.position.x)
	session._post_run("forge_benchmark")
	check(session.street_feed.id.is_empty(), "Proving benchmark gated during underground chapter")
	profile.earn(2200)
	check(profile.buy_home("prairie_house").begins_with("Finish all three"), "Credits alone cannot buy house")
	for id in HOME.CHAPTER_RACES:
		check(session.street_feed.arm(id), "Street route can arm: " + id)
		var countdown = session.street_feed.gates.duplicate()
		for gate in countdown:
			session.street_feed.tick(gate, 4.5, profile)
		check(profile.street_wins.has(id), "Street run rewards completion: " + id)
	check(profile.buy_home("prairie_house").begins_with("Deed registered"), "Deed unlocks after three distinct timed routes")
	session._return_to_garage()
	check(Vector2(session.craft.position.x, session.craft.position.z).distance_to(HOME.HOMES.prairie_house.bay) < .05, "Recovery uses owned home parking")
	session._post_run("forge_benchmark")
	check(session.street_feed.id == "forge_benchmark", "FORGE benchmark opens")
	checkpoint = PROFILE.new(save)
	check(checkpoint.homes.has("prairie_house") and checkpoint.salvage == 8, "Earned house and craft persist")
	print("Hollow Creek smoke finished. Failures: ", failures.size())
	DirAccess.remove_absolute(save)
	quit(0 if failures.is_empty() else 1)
