extends SceneTree
const DATA := preload("res://scripts/market/catalog.gd")
const LIBRARY_CRAFT := preload("res://scripts/world/library_craft.gd")
const PROFILE := preload("res://scripts/market/progress.gd")
const ROOM := preload("res://scripts/market/shop_interior.gd")
const OLD_IDS := ["yardbird","kite","violet","forge07","codex","dunbar_yard_tug","slipstream_d2","breakwater_d2","kestrel_k21","axiom_x4"]
const OLD_PRICES := [0,420,560,640,540,380,930,980,1480,2650]
const COUNTS := {"E":10,"D":11,"C":11,"B":9,"A":7,"Exotic":6}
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

func tap(button: Button) -> void:
    var point := button.get_global_rect().get_center()
    touch(point,true)
    touch(point,false)
    await process_frame
    await process_frame

func try_purchase(id: String) -> bool:
    var tier: String=DATA.ITEMS[id].vehicle_class
    if tier!=game.shop_panel.fleet_class:
        await tap(game.shop_panel.class_buttons[tier])
    var scroller := game.shop_panel.rows.get_parent() as ScrollContainer
    var button := game.shop_panel.rows.find_child("MarketAction_"+id,true,false) as Button
    if button==null or button.disabled:
        return false
    scroller.ensure_control_visible(button)
    await process_frame
    await tap(button)
    return game.profile.craft==id

func tris(model: Node3D) -> int:
    var n := 0
    for item: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
        for i in item.mesh.get_surface_count():
            var surface: Array=item.mesh.surface_get_arrays(i)
            n+=(surface[Mesh.ARRAY_INDEX].size() if surface[Mesh.ARRAY_INDEX]!=null else surface[Mesh.ARRAY_VERTEX].size())/3
    return n

func run() -> void:
    root.size=Vector2i(1280,720)
    save="user://full-fleet-test-%d.cfg"%Time.get_ticks_usec()
    OS.set_environment("FOUNDRY_SAVE_PATH",save)
    # Write the exact v25 keys and prove the release restores them as-is.
    var previous := ConfigFile.new()
    previous.set_value("profile","version",1)
    previous.set_value("profile","credits",1139)
    previous.set_value("profile","craft","dunbar_yard_tug")
    previous.set_value("profile","owned",OLD_IDS)
    previous.set_value("times","redline",55.75)
    previous.save(save)
    change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
    await process_frame
    await process_frame
    game=current_scene
    var found := {}
    var added: Array[String]=[]
    for id: String in DATA.STOCK.craft:
        check(not found.has(id),"Duplicate integration id "+id)
        found[id]=true
        if not OLD_IDS.has(id):
            added.append(id)
            check(not ResourceLoader.has_cached(DATA.ITEMS[id].model),"Preloaded fleet asset "+id)
    check(found.size()==55 and added.size()==45,"54 paid craft plus starter; 45 fleet and terrain models")
    var class_counts := {}
    for id: String in found:
        if id!="yardbird":
            var tier: String=DATA.ITEMS[id].vehicle_class
            class_counts[tier]=class_counts.get(tier,0)+1
    for tier: String in COUNTS:
        check(class_counts.get(tier,0)==COUNTS[tier],"Fleet class bucket "+tier)
    for i in OLD_IDS.size():
        check(game.profile.is_owned(OLD_IDS[i]) and DATA.ITEMS[OLD_IDS[i]].price==OLD_PRICES[i],"Preserved saved ownership and original price: "+OLD_IDS[i])
    check(game.profile.craft=="dunbar_yard_tug" and game.profile.balance==1139 and is_equal_approx(game.profile.redline_best,55.75),"Restored v25 equipped craft, credits and Redline best")
    check(DATA.ITEMS.forge07.vehicle_class=="E" and DATA.ITEMS.obsidian.vehicle_class=="A","FORGE prototype and A-class remain distinct")
    check(DATA.ITEMS.axiom_codex_helix.vehicle_class=="Exotic","Codex Helix is a separate Exotic")
    check(DATA.ITEMS.crosswind.vehicle_class=="Exotic" and DATA.ITEMS.crosswind.price==3990
        and DATA.maker_of("crosswind")=="Kestrel Dynamics","Crosswind kept its maker, class and price")
    check(not ResourceLoader.exists("res://assets/craft/fleet/crosswind.glb"),"Retired Crosswind must not import in the current project")
    game.walk_controls.set_process_input(false)
    game.player.set_physics_process(false)
    game.player.set_process_unhandled_input(false)
    game.display.hide()
    game.shop_panel.open_panel("craft",game.profile)
    await process_frame
    await process_frame
    var panel = game.shop_panel
    check(panel.fleet_maker=="All" and panel.fleet_class=="All" and panel.rows.find_children("MarketAction_*","Button",true,false).size()==55,"Talon opens across manufacturers")
    for maker: String in DATA.MAKERS:
        check(panel.rows.has_node("Manufacturer_"+DATA.MAKER_BADGES[maker]),"Missing maker group: "+maker)
    await tap(panel.maker_buttons["Merritt Motor Works"])
    var merritt: Array = panel.rows.get_node("Manufacturer_Merritt").get_meta("model_ids")
    check(merritt==["bramble_d4","b2_terrain"],"Merritt offers the budget Bramble D4 before the B2")
    await tap(panel.class_buttons["D"])
    var bramble_buy := panel.rows.find_child("MarketAction_bramble_d4",true,false) as Button
    check(panel.rows.find_children("MarketAction_*","Button",true,false).size()==1 and bramble_buy!=null and bramble_buy.text=="Buy · 960 CR",
        "Merritt D filter shows Bramble for 960 credits")
    await tap(panel.class_buttons["All"])
    await tap(panel.maker_buttons["Kestrel Dynamics"])
    var kestrel: Array = panel.rows.get_node("Manufacturer_Kestrel").get_meta("model_ids")
    check(kestrel.size()==10 and kestrel[0]=="kite" and kestrel[-1]=="crosswind","Kestrel sort runs from starter tier to Exotic")
    check(not panel.class_buttons["Exotic"].disabled and panel.class_buttons["A"].disabled,"Class availability follows the maker")
    await tap(panel.class_buttons["Exotic"])
    check(panel.rows.find_children("MarketAction_*","Button",true,false).size()==1 and panel.rows.find_child("MarketAction_crosswind",true,false)!=null,"Maker and class filters intersect")
    await tap(panel.maker_buttons["Axiom Flight Lab"])
    check(panel.fleet_class=="Exotic" and panel.rows.find_children("MarketAction_*","Button",true,false).size()==2,"Axiom retains two flagships")
    await tap(panel.maker_buttons["Dunbar Utility"])
    check(panel.fleet_class=="All" and panel.rows.find_children("MarketAction_*","Button",true,false).size()==4,"Switching to a maker with no Exotic restores all its models")
    await tap(panel.maker_buttons["All"])
    await tap(panel.class_buttons["Exotic"])
    check(panel.rows.find_children("MarketAction_*","Button",true,false).size()==6 and panel.rows.find_children("Manufacturer_*","HBoxContainer",true,false).size()==5,"Six Exotic craft across five makers")
    check(DATA.maker_of("pivot")=="Marrow Competition" and DATA.maker_of("keel_zero")=="Vantage Aeromotive","Rebalanced Exotic badges")
    check(not await try_purchase("axiom_codex_helix") and game.profile.balance==1139,"Unaffordable Exotic does not replace equipped craft")
    game.profile.earn(150000)
    var balance: int=game.profile.balance
    for id in added:
        if not await try_purchase(id):
            check(false,"Touch purchase did not equip "+id)
            continue
        balance-=int(DATA.ITEMS[id].price)
        check(game.profile.balance==balance,"Debits posted price only: "+id)
        var visual := game.craft.get_node("StarterCraftVisual") as Node3D
        var bounds := LIBRARY_CRAFT._mesh_bounds(visual)
        var coll := game.craft.get_node("CollisionShape3D") as CollisionShape3D
        var fitted := coll.shape as BoxShape3D
        check(visual.get_meta("owned_craft")==id and tris(visual)==DATA.ITEMS[id].triangles,"Mounted delivered mesh and exact triangle count: "+id)
        check(fitted.size.x>=bounds.size.x and fitted.size.y>=bounds.size.y and fitted.size.z>=bounds.size.z,"Road collider encloses "+id)
        var cabin_eye: bool=DATA.ITEMS[id].has("driver_eye")
        var camera_fit: bool=bounds.has_point(game.cockpit.position) if cabin_eye else game.cockpit.position.y>bounds.end.y
        check(bounds.size.x<=2.101 and bounds.size.z<=3.041 and camera_fit,"Road and camera fit "+id)
        check(visual.get_child(0).basis.z.z<0. and game.craft_pace==DATA.ITEMS[id].pace,"Orientation and tuning "+id)
        if id=="crosswind":
            var driver: Node3D=visual.find_child("DriverEye",true,false) as Node3D
            check(driver!=null and game.cockpit.position.is_equal_approx(game.craft.to_local(driver.global_position)),
                "Crosswind cockpit is aligned to its model's driver marker")
            check(game.flight.rank=="Exotic" and is_equal_approx(game.flight.ceiling,135.0),
                "Crosswind keeps Exotic flight tuning")
    var persisted := PROFILE.new(save)
    check(persisted.craft=="axiom_codex_helix" and persisted.balance==balance and is_equal_approx(persisted.redline_best,55.75),"New save preserves wallet and best time")
    for id: String in found:
        check(persisted.is_owned(id),"Saved ownership for "+id)
    game.shop_panel.shut()
    var room := ROOM.new()
    root.add_child(room)
    room.build("craft")
    check(room.showcase_stock.size()==54,"Single rotating pad indexes every sellable craft")
    for id in added:
        check(room.showcase_model(id),"Can rotate to "+id)
        check(room.showcase.get_child_count()==1,"Always one mounted display craft")
        var on_pad := room.showcase.get_child(0) as Node3D
        check(on_pad.get_meta("display_craft")==id and tris(on_pad)==DATA.ITEMS[id].triangles,"Actual mesh loaded on pad: "+id)
        if id=="crosswind":
            var roof := on_pad.find_child("*Canopy*fairing*",true,false) as MeshInstance3D
            var glass_preserved := false
            var fairing_baked := false
            if roof:
                for j: int in roof.mesh.get_surface_count():
                    var material := roof.mesh.surface_get_material(j) as BaseMaterial3D
                    if material==null:
                        continue
                    if material.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:
                        glass_preserved=roof.get_active_material(j)==material
                    else:
                        fairing_baked=roof.get_active_material(j) is ShaderMaterial
            check(glass_preserved and fairing_baked,"Crosswind glass remains clear and rear fairing is baked on the single pad")
    room.queue_free()
    game.shop_panel.open_panel("garage",game.profile)
    await process_frame
    await process_frame
    await tap(game.shop_panel.class_buttons["A"])
    check(game.shop_panel.rows.find_children("MarketAction_*","Button",true,false).size()==7,"Owned class filter shows seven A craft")
    await tap(game.shop_panel.maker_buttons["FORGE"])
    check(game.shop_panel.rows.find_children("MarketAction_*","Button",true,false).size()==3 and game.shop_panel.rows.has_node("Manufacturer_FORGE"),"Garage applies maker and class to owned fleet")
    var picked := game.shop_panel.rows.find_child("MarketAction_obsidian",true,false) as Button
    var scroller := game.shop_panel.rows.get_parent() as ScrollContainer
    scroller.ensure_control_visible(picked)
    await process_frame
    await tap(picked)
    check(game.profile.craft=="obsidian" and game.profile.balance==balance,"Garage swaps to Obsidian without paying")
    game.shop_panel.shut()
    game.display.show()
    game.player.position=Vector3(-1.45,.89,1.20)
    game._interact()
    check(game.driving and game.chase.current,"Full fleet uses correct boarding camera")
    for id in added:
        check(game.profile.use_item(id,false).ok,"Can switch equipped craft to "+id)
        game._apply_craft()
        game._return_to_garage()
        var throttle: Vector2=game.throttle_pad.get_global_rect().get_center()
        touch(throttle,true)
        for frame in 220:
            await physics_frame
        touch(throttle,false)
        check(game.craft.position.z>19. and game.speed>0.,"Garages and accelerates from cradle for "+id)

    var before_swap := ConfigFile.new()
    var old_crosswind_save := "user://crosswind-before-swap-%d.cfg"%Time.get_ticks_usec()
    before_swap.set_value("profile","version",1)
    before_swap.set_value("profile","credits",201)
    before_swap.set_value("profile","craft","crosswind")
    before_swap.set_value("profile","owned",["yardbird","crosswind"])
    check(before_swap.save(old_crosswind_save)==OK,"Saved Crosswind pre-swap fixture")
    var old_crosswind := PROFILE.new(old_crosswind_save)
    check(old_crosswind.craft=="crosswind" and old_crosswind.is_owned("crosswind") and old_crosswind.balance==201,
        "Old Crosswind owners get R9 without repurchasing")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(old_crosswind_save))
    DirAccess.remove_absolute(ProjectSettings.globalize_path(save))
    print("FULL_FLEET_SMOKE: %s | 55 live roster IDs, 45 touch purchases & road passes, exact geometry, save compatibility, maker and class filters, single showcase pad"%("FAIL" if failed else "PASS"))
    quit(1 if failed else 0)
