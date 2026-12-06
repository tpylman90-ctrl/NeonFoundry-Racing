extends SceneTree
const DATA := preload("res://scripts/market/catalog.gd")
const LIBRARY_CRAFT := preload("res://scripts/world/library_craft.gd")
const PROFILE := preload("res://scripts/market/progress.gd")
const IDS := ["codex","dunbar_yard_tug","slipstream_d2","breakwater_d2","kestrel_k21","axiom_x4"]
const EXACT := [42000,42000,44000,44000,42000,42000]
var failed := false
var game: Node
var save := ""

func _initialize() -> void:
    run.call_deferred()

func check(value: bool,msg: String) -> void:
    if not value:
        failed=true
        push_error(msg)

func touch(p: Vector2,down: bool,index := 0) -> void:
    var e := InputEventScreenTouch.new()
    e.index=index
    e.position=p
    e.pressed=down
    root.push_input(e,true)

func select(id: String) -> void:
    if game.shop_panel.kind=="craft" and DATA.ITEMS[id].get("vehicle_class","E")!=game.shop_panel.fleet_class:
        var tier: String=DATA.ITEMS[id].get("vehicle_class","E")
        var point: Vector2=game.shop_panel.class_buttons[tier].get_global_rect().get_center()
        touch(point,true)
        touch(point,false)
        await process_frame
        await process_frame
    var scroller := game.shop_panel.rows.get_parent() as ScrollContainer
    var button := game.shop_panel.rows.find_child("MarketAction_"+id,true,false) as Button
    if button==null or button.disabled:
        check(false,"Cannot choose "+id)
        return
    scroller.ensure_control_visible(button)
    await process_frame
    var p := button.get_global_rect().get_center()
    touch(p,true)
    touch(p,false)
    await process_frame
    await process_frame

func tris(model: Node3D) -> int:
    var n := 0
    for item: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
        for i in item.mesh.get_surface_count():
            var surface: Array=item.mesh.surface_get_arrays(i)
            n+=surface[Mesh.ARRAY_INDEX].size()/3
    return n

func run() -> void:
    root.size=Vector2i(1280,720)
    save="user://roster-test-%d.cfg"%Time.get_ticks_usec()
    OS.set_environment("FOUNDRY_SAVE_PATH",save)
    change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
    await process_frame
    await process_frame
    game=current_scene
    for id: String in IDS:
        var path: String=DATA.ITEMS[id].model
        check(not ResourceLoader.has_cached(path),"Do not load the full fleet at garage startup: "+id)
    game.walk_controls.set_process_input(false)
    game.player.set_physics_process(false)
    game.player.set_process_unhandled_input(false)
    game.display.hide()
    game.shop_panel.open_panel("craft",game.profile)
    await process_frame
    await process_frame
    await select("axiom_x4")
    check(not game.profile.is_owned("axiom_x4") and game.profile.balance==0,"Unaffordable Exotic must not equip")
    var scroller := game.shop_panel.rows.get_parent() as ScrollContainer
    scroller.scroll_vertical=0
    var p := scroller.get_global_rect().get_center()
    touch(p,true)
    var drag := InputEventScreenDrag.new()
    drag.index=0
    drag.position=p-Vector2(0,158)
    drag.relative=Vector2(0,-158)
    root.push_input(drag,true)
    touch(drag.position,false)
    check(scroller.scroll_vertical>100 and game.profile.balance==0,"Finger scroll moves the list without buying")
    game.profile.earn(10000)
    var last: int=game.profile.balance
    for i in IDS.size():
        var id: String=IDS[i]
        await select(id)
        check(game.profile.craft==id and game.profile.is_owned(id),"Touch purchase adds "+id)
        last-=int(DATA.ITEMS[id].price)
        check(game.profile.balance==last,"Credits debit exactly once")
        var fitted := game.craft.get_node("StarterCraftVisual") as Node3D
        check(fitted.get_meta("owned_craft")==id and tris(fitted)==EXACT[i],"Road loads the actual original "+id)
        var collision := game.craft.get_node("CollisionShape3D") as CollisionShape3D
        var hull := collision.shape as BoxShape3D
        var bounds := LIBRARY_CRAFT._mesh_bounds(fitted)
        check(hull.size.x>=bounds.size.x and hull.size.z>=bounds.size.z and hull.size.y>=bounds.size.y,"Road hull fits "+id)
        check(game.cockpit.position.y>bounds.end.y and game.cockpit.position.z<0.,"Hood view clears "+id)
        check(is_equal_approx(bounds.position.y,LIBRARY_CRAFT.ROAD_BASE) and hull.size.x<=2.13 and hull.size.z<=3.05,"Fits the hover height and showroom footprint")
        check(fitted.get_child(0).basis.z.z<0.,"Authoring nose maps to road forward")
        check(game.craft_pace==DATA.ITEMS[id].pace,"Driving setup has the expected tuning")
        check(game.profile.factory_livery(),"Original livery is protected")
        print("CRAFT_FIT %s %s"%[id,bounds.size])
    game.shop_panel.shut()
    game.shop_panel.open_panel("garage",game.profile)
    await process_frame
    await process_frame
    await select("dunbar_yard_tug")
    check(game.profile.craft=="dunbar_yard_tug" and game.profile.balance==last,"Garage equips an owned craft without charging")
    var fresh := PROFILE.new(save)
    check(fresh.craft=="dunbar_yard_tug" and fresh.is_owned("axiom_x4"),"Save preserves equipped craft and earlier purchases")
    game.shop_panel.shut()
    game.display.show()
    game.player.position=Vector3(-1.45,.89,1.20)
    game._interact()
    check(game.driving and game.chase.current,"New closed cockpit boards into chase view")
    game.profile.earn(1200)
    check(game.profile.use_item("violet",true).ok and game.profile.use_item("forge07",true).ok,"Fixture owns the two established low-slung racers")
    for id in IDS+["forge07","violet"]:
        check(game.profile.use_item(id,false).ok,"Fixture can re-equip previously purchased "+id)
        game._apply_craft()
        game._return_to_garage()
        var throttle: Vector2=game.throttle_pad.get_global_rect().get_center()
        touch(throttle,true)
        for frame in 210:
            await physics_frame
        touch(throttle,false)
        if game.craft.get_slide_collision_count()>0:
            var hit: KinematicCollision3D=game.craft.get_slide_collision(0)
            print("DRIVE COLLISION ",hit.get_collider()," ",hit.get_collider_shape()," ",hit.get_position()," ",hit.get_normal())
        check(game.craft.position.z>18. and game.speed>0.,"Touch drives "+id+" past the garage and into the city")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(save))
    print("CRAFT_ROSTER_SMOKE: %s | all six touch purchases, original geometry, thumb scrolling, garage swap, save and drive"%("FAIL" if failed else "PASS"))
    quit(1 if failed else 0)
