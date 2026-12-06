extends SceneTree
const STREET := preload("res://scripts/market/street_shops.gd")
const MAP_WIDGET := preload("res://scripts/world/city_minimap.gd")
const ROOM := preload("res://scripts/market/shop_interior.gd")

func _initialize() -> void:
    run.call_deferred()

func snap(dir: String,file: String, frames: int = 11) -> bool:
    for i in frames:
        await RenderingServer.frame_post_draw
    var im := root.get_texture().get_image()
    return not im.is_empty() and im.get_width()>=850 and im.save_jpg(dir.path_join(file+".jpg"),.91)==OK

func run() -> void:
    var out := OS.get_environment("INTERIOR_CAPTURE_DIR")
    if out.is_empty() or DisplayServer.get_name()=="headless":
        quit(1)
        return
    var save := "user://interior_shots_%d.cfg"%Time.get_ticks_usec()
    OS.set_environment("FOUNDRY_SAVE_PATH",save)
    DirAccess.make_dir_recursive_absolute(out)
    root.size=Vector2i(1280,720)
    change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
    await process_frame
    await process_frame
    var game := current_scene
    if game==null or game.get("profile")==null:
        quit(2)
        return
    game.profile.earn(650)
    game.set_physics_process(false)
    game._set_look(false)
    var photos := Camera3D.new()
    photos.fov=66.
    game.add_child(photos)
    # Each pair is a full-room establishing angle plus an eye-level walk-up.
    var close: Dictionary={
        "craft":[Vector3(-1.45,1.80,3.92),Vector3(4.82,1.05,1.65)],
        "upgrade":[Vector3(-1.35,1.84,4.28),Vector3(4.48,1.00,1.68)],
        "paint":[Vector3(-2.86,1.67,-2.34),Vector3(-5.49,.96,-4.28)],
        "decor":[Vector3(-1.11,1.78,3.97),Vector3(-5.54,1.44,1.20)],
    }
    for shot in [["craft","Talon_Showroom"],["upgrade","Forge_Lab"],["paint","Prism_Studio"],["decor","Bay_And_Beam"]]:
        var id: String=shot[0]
        game._park_at_market(id)
        game.display.hide()
        game.walk_controls.hide()
        var door := STREET.front_door(id)
        var bay := STREET.parking_bay(id)
        var side: float=STREET.SIDES[id]
        photos.position=Vector3(bay.x-6.5*side,3.20,bay.y+10.5*side)
        photos.look_at(Vector3(door.x,2.14,door.y+1.0*side))
        photos.make_current()
        if not await snap(out,shot[1]+"_1_Exterior"):
            quit(3)
            return
        if id=="decor":
            game._begin_shop_entry(id)
            if not await snap(out,"Bay_And_Beam_Automatic_Load",1):
                quit(11)
                return
            for i in 150:
                if game.inside_shop==id and not game.shop_transition.visible:
                    break
                await process_frame
        else:
            game._enter_market(id)
        if game.inside_shop!=id or game.shop_transition.visible:
            quit(4)
            return
        game.display.hide()
        game.walk_controls.hide()
        var origin: Vector3=game.interior.position
        photos.position=origin+Vector3(.25,2.24,6.51)
        photos.look_at(origin+Vector3(-.28,1.60,-3.33))
        photos.make_current()
        if not await snap(out,shot[1]+"_2_Interior"):
            quit(5)
            return
        var view: Array=close[id]
        photos.fov=51.
        photos.position=origin+view[0]
        photos.look_at(origin+view[1])
        if not await snap(out,shot[1]+"_3_Detail"):
            quit(7)
            return
        photos.fov=66.
        if id=="decor":
            for pose in [
                ["5_Fitted_Workbench",Vector3(2.54,1.78,.79),Vector3(6.03,1.39,-1.13)],
                ["6_Lounge_Collection",Vector3(1.17,1.98,3.47),Vector3(5.24,1.10,4.41)],
                ["7_Hardware_To_Orders",Vector3(-.99,1.89,2.15),Vector3(-4.21,1.34,-3.95)],
                ["8_Plinths_And_Lights",Vector3(1.01,1.93,-2.52),Vector3(2.88,1.18,-6.15)],
            ]:
                photos.position=origin+pose[1]
                photos.look_at(origin+pose[2])
                if not await snap(out,"Bay_And_Beam_"+pose[0]):
                    quit(9)
                    return
            photos.position=origin+Vector3(.25,2.24,6.51)
            photos.look_at(origin+Vector3(-.28,1.60,-3.33))
            game.player.position=origin+game.interior.counter_point+Vector3.UP*.88
            game._market_action()
            if not game.shop_panel.showing() or not await snap(out,"Bay_And_Beam_4_Counter"):
                quit(6)
                return
            game._close_market()
        game._exit_market()
    var route: Array = [
        ["Cityform_1_Foundry",Vector3(-3.,4.0,112.),Vector3(-41.,7.30,137.),false],
        ["Cityform_2_Meridian",Vector3(-349.,5.1,242.),Vector3(-307.,11.8,275.),false],
        ["Cityform_3_Exchange",Vector3(-6.1,4.5,392.),Vector3(-49.,26.9,441.),true],
        ["Cityform_4_Canalworks",Vector3(286.,5.2,540.),Vector3(313.,9.5,583.),false],
        ["Cityform_5_Skyline",Vector3(4.2,6.9,952.),Vector3(57.,41.7,1010.),false],
        ["Cityform_6_Tower_District",Vector3(-92.,55.0,812.),Vector3(33.,30.,1023.),false],
        ["Cityform_7_Exchange_Daylight",Vector3(-6.1,4.5,392.),Vector3(-49.,26.9,441.),false],
        ["Cityform_8_Meridian_Skyway",Vector3(-352.,16.1,437.),Vector3(-357.,12.9,515.),true],
        ["Cityform_9_Ridge_Street",Vector3(-2.5,2.9,964.),Vector3(15.,8.,1001.),true]
    ]
    for point in route:
        var where: Vector3=point[1]
        game.player.position=where+Vector3.DOWN*.5
        game.craft.position=where+Vector3(0,-1.,4.)
        game._set_look(point[3])
        game.display.hide()
        game.walk_controls.hide()
        photos.position=where
        photos.look_at(point[2])
        photos.make_current()
        for i in 16:
            game.world.update_streaming(where,Vector3.ZERO)
            await RenderingServer.frame_post_draw
        if not await snap(out,point[0]):
            quit(8)
            return
    var canvas := CanvasLayer.new()
    canvas.layer=15
    root.add_child(canvas)
    var dark := ColorRect.new()
    dark.color=Color("#0e1720")
    dark.size=Vector2(1280.,720.)
    canvas.add_child(dark)
    var map := MAP_WIDGET.new()
    map.size=Vector2(224.,180.)
    map.position=Vector2(247.,38.)
    map.scale=Vector2(3.,3.)
    canvas.add_child(map)
    map.set_vehicle(Vector3(-355.,.65,736.),Vector3.BACK)
    if not await snap(out,"City_7_Accurate_Shop_Pins"):
        quit(10)
        return
    DirAccess.remove_absolute(ProjectSettings.globalize_path(save))
    print("INTERIOR_VIEWPORT: 28 engine frames")
    quit()
