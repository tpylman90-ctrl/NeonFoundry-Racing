extends SceneTree
## Developer-only engine captures. Uses the real cockpit and chase cameras.
func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    if DisplayServer.get_name()=="headless":
        push_error("A drawable display is needed for Press Row inspection")
        quit(1)
        return
    var dir := OS.get_environment("PRESS_CAPTURE_DIR")
    if dir.is_empty():
        quit(2)
        return
    DirAccess.make_dir_recursive_absolute(dir)
    root.size = Vector2i(1280,720)
    change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
    await process_frame
    await process_frame
    var garage := current_scene
    if garage == null or not is_instance_valid(garage.craft):
        quit(3)
        return
    garage.player.position = Vector3(-1.45,.89,1.2)
    garage._interact()
    if not garage.driving:
        quit(4)
        return
    garage.display.hide()
    garage.set_physics_process(false)
    garage.craft.rotation.y = PI
    var shots := [
        [Vector3(1.,.65,19.),"01_Press_Row_Cockpit",false],
        [Vector3(-1.65,.65,32.),"02_Press_Row_Chase",true],
        [Vector3(1.3,.65,73.),"03_Refractory_Hall",true],
    ]
    for shot in shots:
        garage.craft.position = shot[0]
        if shot[2]:
            garage.chase.make_current()
        else:
            garage.cockpit.make_current()
        for i in 8:
            garage.world.update_streaming(garage.craft.position,Vector3.ZERO)
            await RenderingServer.frame_post_draw
        var image := root.get_texture().get_image()
        if image.is_empty() or image.get_width()<850:
            quit(5)
            return
        image.save_jpg(dir.path_join(shot[1]+".jpg"),.9)
    print("PRESS_ROW_VIEWPORT: 3 engine frames")
    quit()
