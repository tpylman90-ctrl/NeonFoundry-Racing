extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, description: String) -> bool:
    if not ok:
        push_error("Garage regression: " + description)
    return ok

func tap(point: Vector2) -> void:
    var event := InputEventScreenTouch.new()
    event.index = 0
    event.position = point
    event.pressed = true
    root.push_input(event, true)
    var release := InputEventScreenTouch.new()
    release.index = 0
    release.position = point
    root.push_input(release, true)

func run() -> void:
    root.size = Vector2i(1280, 720)
    var ok := true
    change_scene_to_file("res://scenes/menu/LaunchMenu.tscn")
    await process_frame
    await process_frame
    var deadline := Time.get_ticks_msec() + 10000
    while current_scene.enter_button.disabled and Time.get_ticks_msec() < deadline:
        await process_frame
    ok = check(not current_scene.enter_button.disabled, "Launch menu ready") and ok
    current_scene.enter_button.pressed.emit()
    while (current_scene == null or current_scene.name != "Walkthrough") and Time.get_ticks_msec() < deadline:
        await process_frame
    if not check(current_scene != null and current_scene.name == "Walkthrough", "Menu opens the garage"):
        quit(1)
        return
    var garage := current_scene
    await physics_frame
    ok = check(garage.walk_controls.touch_mode, "Touch controls enabled") and ok
    ok = check(is_equal_approx(garage.player.position.z, 5.1) and not garage.driving, "Player starts on foot") and ok
    var visual := garage.craft.get_node_or_null("StarterCraftVisual") as Node3D
    if not check(visual != null, "Yardbird visual is fitted to the playable craft"):
        quit(1)
        return
    var imported := visual.find_children("*", "MeshInstance3D", true, false)
    if not check(imported.size() == 1, "Yardbird uses a single imported mesh"):
        quit(1)
        return
    var vehicle_mesh: Mesh = (imported[0] as MeshInstance3D).mesh
    var bounds := vehicle_mesh.get_aabb()
    var hull := garage.craft.get_child(0).shape as BoxShape3D
    ok = check(hull.size.is_equal_approx(Vector3(1.36, .55, 2.60)), "Original collision dimensions preserved") and ok
    ok = check(bounds.size.x <= 1.362 and bounds.size.z <= 2.61, "Visual matches the original footprint") and ok
    ok = check(bounds.end.y < garage.cockpit.position.y and vehicle_mesh.get_surface_count() <= 10,
        "Visual stays below the driver eye and within the material budget") and ok
    var apron: CollisionShape3D = garage.get_node("Garage/ShellCollision/Apron_1")
    var ground: MeshInstance3D = garage.get_node("PracticeWorld/Ground")
    var link: MeshInstance3D = garage.get_node("PracticeWorld/Apron link")
    var seam := apron.global_position.z + (apron.shape as BoxShape3D).size.z * .5
    ok = check(is_equal_approx(seam, ground.global_position.z - (ground.mesh as BoxMesh).size.z * .5), "Ground starts at the apron end") and ok
    ok = check(is_equal_approx(seam, link.global_position.z - (link.mesh as BoxMesh).size.z * .5), "Road overlay does not cover the garage apron") and ok
    garage.player.position = Vector3(-1.45, .89, 1.20)
    await physics_frame
    await process_frame
    ok = check(garage.action.visible and garage.action.text == "Enter Cockpit", "Board button appears in range") and ok
    tap(garage.action.get_global_rect().get_center())
    await physics_frame
    await process_frame
    ok = check(garage.driving and garage.cockpit.current, "One touch boards and stays in the cockpit") and ok
    tap(garage.view.get_global_rect().get_center())
    ok = check(garage.chase.current, "Camera button switches to chase") and ok
    var before: Vector3 = garage.craft.position
    ok = check(not garage.dusk_on and not garage.mood.extras.visible,"Daylight art is on by default") and ok
    tap(garage.look_button.get_global_rect().get_center())
    ok = check(garage.dusk_on and garage.mood.extras.visible and garage.mood.probe.visible,"Touch switches exactly once to Night and enables its reflection") and ok
    ok = check(garage.chase.current and garage.craft.position.is_equal_approx(before),"Look toggle does not move the craft or camera") and ok
    tap(garage.look_button.get_global_rect().get_center())
    ok = check(not garage.dusk_on and not garage.mood.extras.visible and garage.look_button.text.contains("Daylight"),"Touch restores the Daylight look") and ok
    for layer in garage.world.legacy_road_paint:
        ok = check(not layer.visible,"Baked paint must not stack over the raised legacy paint") and ok
    ok = check(not garage.world.legacy_road_paint.is_empty(),"Legacy paint is retained for Night") and ok
    var throttle := InputEventScreenTouch.new()
    throttle.index = 2
    throttle.pressed = true
    throttle.position = garage.throttle_pad.get_global_rect().get_center()
    root.push_input(throttle, true)
    for i in range(450):
        await physics_frame
    var release := InputEventScreenTouch.new()
    release.index = 2
    release.position = throttle.position
    root.push_input(release, true)
    ok = check(garage.craft.position.z > 135., "Touch throttle drives through the Press Row arch and pipe bridge") and ok
    ok = check(garage.minimap.visible and garage.return_button.visible, "Free Drive shows navigation and recovery") and ok
    tap(garage.return_button.get_global_rect().get_center())
    await physics_frame
    await process_frame
    ok = check(garage.craft.position.z < 1.0 and garage.driving and is_zero_approx(garage.speed), "Return to Garage restores the cradle") and ok
    tap(garage.action.get_global_rect().get_center())
    await physics_frame
    await process_frame
    ok = check(not garage.driving and garage.player.get_node("Camera3D").current, "Park button returns to walking camera") and ok
    if ok:
        print("GARAGE_TOUCH_SMOKE: PASS")
    quit(0 if ok else 1)
