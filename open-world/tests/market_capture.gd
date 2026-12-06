extends SceneTree
const DATA := preload("res://scripts/market/catalog.gd")

func _initialize() -> void:
    run.call_deferred()

func save(dir: String, file: String) -> bool:
    for i in 10:
        await RenderingServer.frame_post_draw
    var img := root.get_texture().get_image()
    if img.is_empty() or img.get_width()<850:
        return false
    return img.save_jpg(dir.path_join(file+".jpg"),.90)==OK

func run() -> void:
    if DisplayServer.get_name()=="headless":
        quit(1)
        return
    var dir := OS.get_environment("MARKET_CAPTURE_DIR")
    if dir.is_empty():
        quit(2)
        return
    var fixture := "user://market_capture_demo_%d.cfg"%Time.get_ticks_usec()
    OS.set_environment("FOUNDRY_SAVE_PATH",fixture)
    DirAccess.make_dir_recursive_absolute(dir)
    root.size=Vector2i(1280,720)
    change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
    await process_frame
    await process_frame
    var game := current_scene
    if game==null or game.get("profile")==null:
        quit(3)
        return
    # Isolated visual fixture only; the shipped player still starts with zero credits.
    game.profile.earn(650)
    game.player.position=Vector3(-1.45,.89,1.2)
    game._interact()
    if not game.driving:
        quit(4)
        return
    game.set_physics_process(false)
    game.display.hide()
    game._set_look(false)
    var camera := Camera3D.new()
    camera.fov=66.
    game.add_child(camera)
    camera.make_current()
    var sites := [
        ["craft",1.,"01_Talon_Motors"],["upgrade",-1.,"02_Forge_Dynamics"],
        ["paint",-1.,"03_Prism_Finish"],["decor",1.,"04_Bay_And_Beam"],
    ]
    for site in sites:
        var p: Vector2 = DATA.PLACES[site[0]].position
        game.craft.position=Vector3(p.x,.65,p.y-9.0)
        for i in 12:
            game.world.update_streaming(game.craft.position,Vector3.ZERO)
            await process_frame
        camera.position=Vector3(p.x+float(site[1])*3.1,4.4,p.y-18.0)
        camera.look_at(Vector3(p.x+float(site[1])*21.4,2.85,p.y))
        if not await save(dir,site[2]):
            quit(5)
            return
    game.craft.position=Vector3(0,.65,211)
    camera.position=Vector3(1.3,4.55,191.)
    camera.look_at(Vector3(22.2,2.5,211.))
    game._market_action()
    if not game.shop_panel.showing() or not await save(dir,"05_Showroom_Menu"):
        quit(6)
        return
    game._close_market()
    game.display.hide()
    game.profile.use_item("toolwall",true)
    game.profile.use_item("pad",true)
    game.profile.use_item("plinth",true)
    game.furniture.update_placements(game.profile)
    game.craft.position=Vector3(0,.65,-.46)
    camera.position=Vector3(-3.4,2.32,5.82)
    camera.look_at(Vector3(2.84,1.25,2.15))
    if not await save(dir,"06_Decorated_Garage"):
        quit(7)
        return
    DirAccess.remove_absolute(ProjectSettings.globalize_path(fixture))
    print("MARKET_VIEWPORT: 6 engine frames")
    quit()
