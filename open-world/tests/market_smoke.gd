extends SceneTree
const DATA := preload("res://scripts/market/catalog.gd")
const STREETS := preload("res://scripts/market/street_shops.gd")
const MINIMAP := preload("res://scripts/world/city_minimap.gd")
const ROOM := preload("res://scripts/market/shop_interior.gd")
const PROFILE := preload("res://scripts/market/progress.gd")
var failed := false
var game: Node
var profile_path := ""

func _initialize() -> void:
    run.call_deferred()

func require(ok: bool, msg: String) -> void:
    if not ok:
        failed=true
        push_error("Market regression: "+msg)

func tap(p: Vector2) -> void:
    var a := InputEventScreenTouch.new()
    a.index=0
    a.pressed=true
    a.position=p
    root.push_input(a,true)
    var b := InputEventScreenTouch.new()
    b.index=0
    b.pressed=false
    b.position=p
    root.push_input(b,true)

func stop_at(p: Vector2) -> void:
    game.craft.position=Vector3(p.x,.65,p.y)
    game.speed=0.
    game.craft.velocity=Vector3.ZERO
    await physics_frame
    await process_frame
    await process_frame

func walk_to(where: Vector3) -> void:
    var target := Vector2(where.x,where.z)
    for i in 255:
        var v := target-Vector2(game.player.position.x,game.player.position.z)
        if v.length()<.56:
            break
        game.player.rotation.y=atan2(-v.x,-v.y)
        game.walk_controls.movement=Vector2(0,-1)
        await physics_frame
    game.walk_controls.movement=Vector2.ZERO
    await process_frame
    require(target.distance_to(Vector2(game.player.position.x,game.player.position.z))<.85,"Walkable aisle reached %s from %s"%[where,game.player.position])

func cross_on_touch(id: String, door: Vector2, side: float) -> bool:
    var target:=Vector2(door.x+side*.80,door.y)
    var angle:=target-Vector2(game.player.position.x,game.player.position.z)
    game.player.rotation.y=atan2(-angle.x,-angle.y)
    var stick:=Vector2(126,root.get_visible_rect().size.y-126)
    var finger:=InputEventScreenTouch.new()
    finger.index=0
    finger.position=stick
    finger.pressed=true
    root.push_input(finger,true)
    var drag:=InputEventScreenDrag.new()
    drag.index=0
    drag.position=stick+Vector2(0,-65)
    drag.relative=Vector2(0,-65)
    root.push_input(drag,true)
    require(game.walk_controls.movement.y<-.5,"Joystick delivers forward movement")
    var saw_overlay:=false
    for i in range(110):
        await physics_frame
        if game.shop_transition.visible:
            saw_overlay=true
        if game.inside_shop==id and not game.shop_transition.visible:
            break
    var release:=InputEventScreenTouch.new()
    release.index=0
    release.position=drag.position
    release.pressed=false
    root.push_input(release,true)
    require(saw_overlay,"Door paints a named loading card")
    require(game.walk_controls.move_finger==-1 and game.walk_controls.movement.is_zero_approx(),"Walking input is reset through the load")
    return game.inside_shop==id and not game.shop_transition.visible

func open_site(kind: String) -> bool:
    var p: Vector2=DATA.PLACES[kind].position
    await stop_at(p)
    if kind=="courier":
        tap(game.market_button.get_global_rect().get_center())
    else:
        require(not game.market_button.visible and not game.shop_panel.showing(),"No vendor shortcut from the road")
        var bay := STREETS.parking_bay(kind)
        var approach := STREETS.road_approach(kind)
        var side: float=STREETS.SIDES[kind]
        require(STREETS.valid_approach(kind),"Shop entrance is on a connected road: "+kind)
        require(MINIMAP.pin_world(kind)==bay and signf(MINIMAP.pin_offset(kind).x)==side,"Pin marks the real bay on the correct road side: "+kind)
        await physics_frame
        var space: PhysicsDirectSpaceState3D=game.craft.get_world_3d().direct_space_state
        for z: float in [-1.30,0.,1.30]:
            var from:=Vector3(approach.x,.62,approach.y+z)
            var to:=Vector3(bay.x+side*.60,.62,bay.y+z)
            var ray:=PhysicsRayQueryParameters3D.create(from,to,1,[game.craft.get_rid(),game.player.get_rid()])
            require(space.intersect_ray(ray).is_empty(),"Road-to-bay drive entrance is unblocked: "+kind)
        await stop_at(bay)
        require(game.market_button.visible,"Marked parking action at "+kind)
        tap(game.market_button.get_global_rect().get_center())
        await physics_frame
        await process_frame
        require(not game.driving and game.parked_shop==kind and game.inside_shop.is_empty(),"Parking spawns the player outside, not in the shop")
        var door := STREETS.front_door(kind)
        var plane:=door.x-side*STREETS.DOOR_INSET
        require(not STREETS.crossed_door(kind,Vector3(plane-side*.28,.9,door.y+1.25),Vector3(plane+side*.22,.9,door.y+1.25)),"Walking beside the doorway cannot load")
        require(not STREETS.crossed_door(kind,Vector3(plane+side*.19,.9,door.y),Vector3(plane-side*.20,.9,door.y)),"The outward crossing cannot reload the room")
        await walk_to(Vector3(door.x-side*.97,.9,door.y))
        require(not game.market_button.visible and not game.shop_transition.visible and game.inside_shop.is_empty(),"Waiting near the door does not load or reveal the old button")
        require(await cross_on_touch(kind,door,side),"Touch-stick crossing enters the showroom without tapping")
        require(is_instance_valid(game.interior) and game.inside_shop==kind and not game.shop_panel.showing(),"Door opens a free-walk interior")
        if not is_instance_valid(game.interior):
            return false
        require(game._market_target()=="exit","Counter cannot be used from the door")
        var o: Vector3=game.interior.position
        var desk: Vector3=game.interior.counter_point
        require(game.interior.find_children("*","Light3D",true,false).is_empty(),"Every shop uses the pre-baked light rig")
        var fixtures := game.interior.features.get_node_or_null("Retail asset library") as Node3D
        var counts := {"craft":4,"upgrade":4,"paint":5,"decor":6}
        require(fixtures!=null and fixtures.get_child_count()==counts[kind],"The correct shop's retail models are present")
        if fixtures:
            for node in fixtures.find_children("*","MeshInstance3D",true,false):
                var shader := node.get_active_material(0) as ShaderMaterial
                require(shader!=null and shader.get_shader_parameter("has_diffuse"),"Vendor model keeps its texture under baked light")
        require(not game.garage_lights_on,"No garage fill lamps render during the shop visit")
        require(game.mood.extras.find_children("*","OmniLight3D",true,false).is_empty(),"City fixture lamps use the baked road field")
        if kind=="craft":
            var pad: Node3D=game.interior.showcase
            var timer: Timer=game.interior.showcase_timer
            require(not timer.is_stopped() and timer.wait_time==12.,"The showroom rotates automatically")
            var lineup := ["violet","forge07","codex","dunbar_yard_tug","slipstream_d2","breakwater_d2","kestrel_k21","axiom_x4","dock_runner","leadfoot"]
            for i in lineup.size():
                require(pad.get_child_count()==1,"Only one craft occupies the display pad")
                var sample := pad.get_child(0) as Node3D
                require(sample.get_meta("display_craft")==lineup[i],"Showcase cycles across the paid lineup")
                var price: int=DATA.ITEMS[lineup[i]].price
                require(game.interior.showcase_price.text.contains(str(price)+" CR"),"Showcase sign follows the displayed model")
                if i<2:
                    require(tris(sample)==[49991,33644][i],"Violet and native FORGE R2 use the expected meshes")
                if i==1:
                    require(sample.get_meta("forge_visual_revision","")=="native_r2","Showroom mounts native FORGE 07 R2")
                    var pane := sample.find_child("Glazing_Mesh",true,false) as MeshInstance3D
                    var glass: BaseMaterial3D = pane.get_active_material(0) as BaseMaterial3D if pane else null
                    require(glass!=null and glass.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED,"Talon keeps R2 glass transparent")
                if i==0:
                    timer.start(.05)
                    await timer.timeout
                    timer.start(12.)
                elif i<lineup.size()-1:
                    timer.timeout.emit()
            require(game.interior.features.get_node_or_null("FORGE 07 showroom display")==null,"The second plinth is gone")

        if kind=="decor":
            require(game.interior.features.get_node("Fitted merchandise samples").get_child_count()==4,"All four true product samples are present")
            for point: Vector2 in [Vector2(0,3.75),Vector2(3.67,3.06),Vector2(3.67,.58),Vector2(3.67,-2.57),Vector2(-.5,-2.57),Vector2(-3.72,-2.57)]:
                await walk_to(o+Vector3(point.x,.88,point.y))
        await walk_to(o+Vector3(desk.x,.88,4.32))
        await walk_to(o+Vector3(desk.x,.88,desk.z))
        require(game._market_target()=="counter:"+kind,"Counter reached through the actual room collision")
        tap(game.market_button.get_global_rect().get_center())
    await process_frame
    await process_frame
    var ok: bool=game.shop_panel.showing() and game.shop_panel.kind==kind
    require(ok,"Touch opened "+kind)
    return ok

func close() -> void:
    if game.shop_panel.showing():
        tap(game.shop_panel.close_button.get_global_rect().get_center())
        await process_frame
        require(not game.shop_panel.showing(),"Touch closes the shop menu")
    if is_instance_valid(game.interior):
        var spot: String=game.inside_shop
        var parked: Vector3=game.craft.position
        var o: Vector3=game.interior.position
        var desk: Vector3=game.interior.counter_point
        await walk_to(o+Vector3(desk.x,.88,4.31))
        await walk_to(o+ROOM.SPAWN)
        require(game._market_target()=="exit","The exit is walkable")
        tap(game.market_button.get_global_rect().get_center())
        await physics_frame
        await process_frame
        for i in 36:
            await physics_frame
        require(game.entering_shop.is_empty() and not game.shop_transition.visible,"Returning to the street never triggers the door again")
        require(game.inside_shop.is_empty() and not game.driving and game.craft.position.is_equal_approx(parked),"Door returns next to the same parked craft")
        var bay := STREETS.parking_bay(spot)
        var side: float=STREETS.SIDES[spot]
        await walk_to(Vector3(bay.x+side*1.31,.91,bay.y))
        require(game.action.visible,"Player can reboard the parked craft")
        tap(game.action.get_global_rect().get_center())
        await physics_frame
        await process_frame
        require(game.driving,"One touch reboards after a shop visit")

func tris(holder: Node3D) -> int:
    var result := 0
    for part in holder.find_children("*","MeshInstance3D",true,false):
        for i in part.mesh.get_surface_count():
            var a: Array=part.mesh.surface_get_arrays(i)
            result += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX]!=null else a[Mesh.ARRAY_VERTEX].size())/3
    return result

func click_stock(id: String) -> void:
    if game.shop_panel.kind=="craft" and DATA.ITEMS[id].get("vehicle_class","E")!=game.shop_panel.fleet_class:
        var tier: String=DATA.ITEMS[id].get("vehicle_class","E")
        var point: Vector2=game.shop_panel.class_buttons[tier].get_global_rect().get_center()
        tap(point)
        await process_frame
        await process_frame
    var button := game.shop_panel.rows.find_child("MarketAction_"+id,true,false) as Button
    require(button!=null and not button.disabled,"Stock item is selectable: "+id)
    if not button or button.disabled:
        return
    var view := game.shop_panel.rows.get_parent() as ScrollContainer
    view.ensure_control_visible(button)
    await process_frame
    tap(button.get_global_rect().get_center())
    await process_frame
    await process_frame

func tap_first() -> void:
    var button: Button=game.shop_panel.first_action
    if not is_instance_valid(button):
        require(false,"Scrollable action exists")
        return
    var view := game.shop_panel.rows.get_parent() as ScrollContainer
    view.ensure_control_visible(button)
    await process_frame
    tap(button.get_global_rect().get_center())
    await process_frame
    await process_frame

func run_delivery() -> void:
    if not await open_site("courier"):
        return
    var before: int=game.profile.balance
    await tap_first()
    require(game.courier.running and not game.shop_panel.showing(),"Touch starts a free courier run")
    # This fixture advances through the real checkpoint coordinates continuously.
    for z in range(143,415,3):
        game.craft.position=Vector3(0,.65,z)
        await physics_frame
    require(not game.courier.running and game.profile.balance==before+650,"Completing all gates credits once")

func run() -> void:
    root.size=Vector2i(1280,720)
    profile_path="user://market_test_%d.cfg"%Time.get_ticks_usec()
    OS.set_environment("FOUNDRY_SAVE_PATH",profile_path)
    change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
    await process_frame
    await process_frame
    game=current_scene
    if game==null or game.get("profile")==null:
        require(false,"Gameplay ready with economy profile")
        quit(1)
        return
    require(game.profile.balance==0 and not game.profile.is_owned("kite"),"First session starts with no currency")
    game.player.position=Vector3(-1.45,.89,1.2)
    await physics_frame
    await process_frame
    tap(game.action.get_global_rect().get_center())
    await process_frame
    require(game.driving,"Touch boards starting craft")
    require(game.sidewalk_button.visible and game.world.urban_visible,"City Kit comparison starts enabled")
    tap(game.sidewalk_button.get_global_rect().get_center())
    await process_frame
    require(not game.world.urban_visible,"Touch disables the added props without a reload")
    for cell in game.world.resident.values():
        for model in cell.get_children():
            require(model.name!="UrbanKit","No added prop batches remain active in the baseline")
    tap(game.sidewalk_button.get_global_rect().get_center())
    await process_frame
    require(game.world.urban_visible,"Touch restores the added props")

    if await open_site("craft"):
        await click_stock("kite")
        require(game.profile.balance==0 and game.profile.craft=="yardbird","Insufficient funds prevent the sale")
        var grade: Button=game.shop_panel.class_buttons["A"]
        tap(grade.get_global_rect().get_center())
        await process_frame
        await process_frame
        var preview := game.shop_panel.rows.find_child("MarketPreview_obsidian",true,false) as Button
        require(preview!=null,"Talon A-class filter exposes a preview option")
        if preview:
            var scroller := game.shop_panel.rows.get_parent() as ScrollContainer
            scroller.ensure_control_visible(preview)
            await process_frame
            tap(preview.get_global_rect().get_center())
            await process_frame
            require(not game.shop_panel.showing() and game.interior.showcase.get_child_count()==1 and game.interior.showcase.get_child(0).get_meta("display_craft")=="obsidian","Tap Show on pad closes the catalog and changes the actual showroom model")
            require(game.profile.balance==0 and game.profile.craft=="yardbird","Showing a demo never spends credits or changes the equipped craft")
        await close()
    await run_delivery()
    if await open_site("craft"):
        await click_stock("kite")
        require(game.profile.balance==230 and game.craft.get_node("StarterCraftVisual").get_meta("owned_craft")=="kite","Paid showroom purchase equips a new model")
        await close()
    if await open_site("upgrade"):
        await tap_first()
        require(game.profile.balance==10 and is_equal_approx(game.profile.speed_factor(),1.09),"Upgrade consumes earned credits and changes the speed limit factor")
        await close()
    await run_delivery()
    if await open_site("paint"):
        await tap_first()
        var overrides := 0
        for visual in game.craft.get_node("StarterCraftVisual").find_children("*","MeshInstance3D",true,false):
            for k in visual.mesh.get_surface_count():
                if visual.get_surface_override_material(k):
                    overrides+=1
        require(game.profile.balance==585 and game.profile.paint=="petrol" and overrides>0,"Paint purchase recolors the craft")
        await close()
    if await open_site("decor"):
        await tap_first()
        require(game.profile.balance==460 and game.furniture.has_node("toolwall"),"Garage store purchase places the owned object")
        await close()
    game._return_to_garage()
    await physics_frame
    await process_frame
    tap(game.action.get_global_rect().get_center())
    await physics_frame
    await process_frame
    require(not game.driving and game.furniture.has_node("toolwall"),"Furniture is present when returning to the garage")
    tap(game.market_button.get_global_rect().get_center())
    await process_frame
    await process_frame
    require(game.shop_panel.kind=="garage","Decorate spot is reachable on foot")
    await tap_first()
    require(not game.furniture.has_node("toolwall") and game.profile.balance==460 and game.profile.is_owned("toolwall"),"Storing décor is free and preserves ownership")
    await tap_first()
    require(game.furniture.has_node("toolwall") and game.profile.balance==460,"Placing owned décor again does not recharge")
    await close()
    var reloaded := PROFILE.new(profile_path)
    require(reloaded.balance==460 and reloaded.craft=="kite" and reloaded.paint=="petrol"
        and reloaded.placements.wall=="toolwall" and reloaded.mods.drive==1,"A fresh profile loads purchases, wallet and placement")
    var invalid: Dictionary = reloaded.use_item("not-an-item",true)
    require(not invalid.ok and reloaded.balance==460,"Invalid purchase cannot alter wallet")
    game.player.position=Vector3(-1.45,.89,1.2)
    await physics_frame
    await process_frame
    tap(game.action.get_global_rect().get_center())
    await process_frame
    require(game.driving,"Reboard from the garage before earning Violet credits")
    await run_delivery()
    if await open_site("craft"):
        await click_stock("violet")
        require(game.profile.balance==550 and game.profile.is_owned("violet") and game.profile.craft=="violet","560 earned credits buy and equip Violet R9")
        var visual := game.craft.get_node("StarterCraftVisual") as Node3D
        require(visual.get_meta("owned_craft")=="violet" and tris(visual)==20992,"Driving craft mounts the reduced mesh instead of the showroom mesh")
        require(visual.get_child(0).transform.basis.z.z < -2.6,"Front of imported car faces its direction of travel")
        require(not game.profile.use_item("ivory",true).ok and game.profile.balance==550,"Unusable custom paint does not charge the player")
        await click_stock("forge07")
        require(game.profile.balance==550 and game.profile.craft=="violet" and not game.profile.is_owned("forge07"),"The price gate rejects an unfunded FORGE 07 order")

        await close()
        require(game.chase.current,"Boarding Violet R9 defaults to the chase camera")
        tap(game.view.get_global_rect().get_center())
        await process_frame
        require(game.cockpit.current and game.cockpit.position.y>.65,"Alternate camera stays above the closed canopy")
        var before: Vector3=game.craft.position
        var press := InputEventScreenTouch.new()
        press.index=0
        press.pressed=true
        press.position=game.throttle_pad.get_global_rect().get_center()
        root.push_input(press,true)
        for i in 24:
            await physics_frame
        press=press.duplicate() as InputEventScreenTouch
        press.pressed=false
        root.push_input(press,true)
        require(game.craft.position.distance_to(before)>.25 and game.speed>0.,"The purchased craft drives under actual touch throttle")
        reloaded=PROFILE.new(profile_path)
        require(reloaded.craft=="violet" and reloaded.is_owned("kite") and reloaded.balance==550,"Violet unlock survives a fresh save reload")
    await run_delivery()
    if await open_site("craft"):
        await click_stock("forge07")
        require(game.profile.balance==560 and game.profile.is_owned("forge07") and game.profile.craft=="forge07","640 earned credits buy and equip FORGE 07")
        var visual := game.craft.get_node("StarterCraftVisual") as Node3D
        require(visual.get_meta("owned_craft")=="forge07" and tris(visual)==33644 and visual.get_meta("forge_visual_revision","")=="native_r2","Driving mounts the exact native R2 model")
        require(visual.get_child(0).transform.basis.z.z<-.31,"The nose faces forward in the driving rig")
        var hull := game.craft.get_node("CollisionShape3D") as CollisionShape3D
        require((hull.shape as BoxShape3D).size.is_equal_approx(Vector3(1.59,.84,2.82)),"The wider road model has a matching collision hull")
        require(not game.profile.use_item("orchid",true).ok and game.profile.balance==560,"Works livery stays intact and unavailable paint cannot charge")
        await click_stock("kite")
        require(game.profile.craft=="kite" and game.profile.balance==560,"Switch to an owned craft without paying again")
        await click_stock("forge07")
        require(game.profile.craft=="forge07" and game.profile.balance==560,"Re-equip FORGE 07 without being charged twice")
        await close()
        require(game.driving and game.chase.current,"One touch boards FORGE 07 in chase view")
        tap(game.view.get_global_rect().get_center())
        await process_frame
        var pilot := game.craft.get_node("StarterCraftVisual").find_child("DriverEye",true,false) as Node3D
        require(game.cockpit.current and pilot!=null and game.cockpit.global_position.distance_to(pilot.global_position)<.025,"First-person view is placed at the modeled pilot eye")
        var start: Vector3=game.craft.position
        var forward: Vector3=-game.craft.basis.z
        var accel := InputEventScreenTouch.new()
        accel.index=0
        accel.pressed=true
        accel.position=game.throttle_pad.get_global_rect().get_center()
        root.push_input(accel,true)
        for i in 24:
            await physics_frame
        accel=accel.duplicate() as InputEventScreenTouch
        accel.pressed=false
        root.push_input(accel,true)
        require((game.craft.position-start).dot(forward)>.25 and game.speed>0.,"FORGE 07 accelerates forward with touch controls")
        reloaded=PROFILE.new(profile_path)
        require(reloaded.craft=="forge07" and reloaded.is_owned("forge07") and reloaded.is_owned("violet") and reloaded.balance==560,"New save session restores FORGE 07 and retains the earlier roster")
        change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
        await process_frame
        await process_frame
        game=current_scene
        var restarted := game.craft.get_node("StarterCraftVisual") as Node3D
        require(game.profile.craft=="forge07" and restarted.get_meta("owned_craft")=="forge07" and tris(restarted)==33644,"Actually relaunch to the garage with FORGE 07 parked")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(profile_path))
    if not failed:
        print("MARKET_SMOKE: PASS | automatic shop entries, single-pad rotation, purchases, Violet and FORGE 07 touch drives, and fresh scene reload")
    quit(1 if failed else 0)
