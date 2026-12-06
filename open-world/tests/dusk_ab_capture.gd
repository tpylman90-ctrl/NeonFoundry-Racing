extends SceneTree
## Identical driving poses with the runtime look toggle, photographed in Godot.
func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    if DisplayServer.get_name()=="headless":
        quit(1)
        return
    var dir := OS.get_environment("DUSK_CAPTURE_DIR")
    if dir.is_empty():
        quit(2)
        return
    DirAccess.make_dir_recursive_absolute(dir)
    root.size = Vector2i(1280,720)
    change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
    await process_frame
    await process_frame
    var garage := current_scene
    if garage==null or not is_instance_valid(garage.craft):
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
        [Vector3(-1.5,.65,81.),"01_Pipe_Bridge",true],
        [Vector3(3.6,.65,119.),"02_Ion_Service",false],
        [Vector3(-1.65,.65,293.),"03_Exchange_Transit",true],
    ]
    for shot in shots:
        garage.craft.position = shot[0]
        garage.cockpit.rotation.y = .16 if shot[1]=="02_Ion_Service" else 0.
        if shot[2]:
            garage.chase.make_current()
        else:
            garage.cockpit.make_current()
        for case in [false,true]:
            garage._set_look(case)
            if garage.dusk_on != case or garage.mood.extras.visible != case:
                quit(5)
                return
            for i in 14:
                garage.world.update_streaming(garage.craft.position,Vector3.ZERO)
                await RenderingServer.frame_post_draw
            var image := root.get_texture().get_image()
            if image.is_empty() or image.get_width()<850:
                quit(6)
                return
            image.save_jpg(dir.path_join(shot[1]+("_Dusk.jpg" if case else "_Original.jpg")),.92)
    print("DUSK_AB_VIEWPORT: 6 engine frames")
    quit()
