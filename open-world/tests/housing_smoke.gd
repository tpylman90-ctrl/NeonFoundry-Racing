extends SceneTree
const HOME:=preload("res://scripts/housing/home_catalog.gd")
const FRONT:=preload("res://scripts/housing/home_frontage.gd")
const IN:=preload("res://scripts/housing/home_room.gd")
const PROFILE:=preload("res://scripts/market/progress.gd")
var failed:=false
var nonce:=0
func _initialize()->void: run.call_deferred()
func check(ok:bool,msg:String)->void:
    if not ok: failed=true;push_error(msg)
func touch(point:Vector2,down:=true)->void:
    var e:=InputEventScreenTouch.new()
    e.position=point
    e.index=0
    e.pressed=down
    root.push_input(e,true)
func settle()->void:
    await process_frame
    await process_frame
func menu_button(game:Node,key:String)->void:
    await settle()
    for b:Button in game.home_panel.buttons:
        if b.get_meta("key")==key:
            var point:=b.get_global_rect().get_center()
            touch(point)
            touch(point,false)
            await settle()
            return
    check(false,"Panel button was missing: "+key)
func move_walk(game:Node,target:Vector3)->void:
    # Move the actual walking body at normal walking speed (no jump/warp/liquid floor).
    var tick:=0
    while Vector2(game.player.position.x,game.player.position.z).distance_to(Vector2(target.x,target.z))>1.15 and tick<620:
        var world_dir:Vector3=game.player.position.direction_to(Vector3(target.x,game.player.position.y,target.z))
        var local:Vector3=game.player.basis.inverse()*world_dir
        game.walk_controls.movement=Vector2(local.x,local.z)
        tick+=1
        await physics_frame
    game.walk_controls.movement=Vector2.ZERO
    await settle()
    check(tick<620,"Walkable approach to "+str(target))
func action(game:Node)->void:
    await settle()
    var point:Vector2=game.market_button.get_global_rect().get_center()
    touch(point)
    touch(point,false)
    await settle()
func visit(game:Node,id:String)->void:
    var bay:Vector2=HOME.HOMES[id].bay
    var front:Vector2=HOME.HOMES[id].front
    var p:=Vector3(bay.x,0,bay.y)
    game.craft.position=p+Vector3.UP*(game.world.elevation(p)+.65)
    game.speed=0.
    game.craft.velocity=Vector3.ZERO
    for j in 55: game.world.update_streaming(p,Vector3.ZERO)
    await settle()
    check(game._market_target()=="home:park:"+id,"Parking interaction appears at this address.")
    await action(game)
    check(not game.driving and game.home_parked==id,"Touch parked and exited craft.")
    var foot:=FRONT.spawn(game.world.region,id,"door",.91)+Vector3(front.x*1.25,0.,0.)
    await move_walk(game,foot)
    check(game._market_target()=="home:visit","Door interaction reached on foot.")
    await action(game)
    check(game.home_panel.showing(),"Deed UI visible.")
    var initial:int=game.profile.balance
    await menu_button(game,"buy")
    for j in 35: await physics_frame
    await settle()
    check(game.inside_home==id and not game.world.visible and game.profile.balance==initial-int(HOME.HOMES[id].price),"Deed saved, owned interior loaded.")
    print("HOME_WALK %s | bay %s | door %s | interior %s"%[id,bay,foot,game.inside_home])
func run()->void:
    root.size=Vector2i(1280,720)
    var path:="user://housing-smoke-%d.cfg"%Time.get_ticks_usec()
    var old:=ConfigFile.new()
    old.set_value("profile","version",1)
    old.set_value("profile","credits",9500)
    old.set_value("profile","owned",["yardbird","factory","kite"])
    old.set_value("profile","craft","yardbird")
    old.set_value("profile","paint","factory")
    old.set_value("upgrades","drive",1)
    old.save(path)
    OS.set_environment("FOUNDRY_SAVE_PATH",path)
    change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
    await settle()
    var game:=current_scene
    check(game.profile.balance==9500 and game.profile.homes.is_empty() and game.profile.mods.drive==1,"Legacy save migration.")
    game.player.position=Vector3(-1.45,.89,1.2)
    game._interact()
    await settle()
    await visit(game,"trinity_flat")
    if game.inside_home=="":
        quit(1)
        return
    await move_walk(game,game.home.position+IN.TRIM)
    await action(game)
    await menu_button(game,"upgrade")
    check(game.profile.homes.trinity_flat.upgrade,"Finish upgrades are bought in the actual home.")
    await menu_button(game,"close")
    await move_walk(game,game.home.position+IN.FEED)
    await action(game)
    await menu_button(game,"run:trinity_dash")
    check(game.inside_home.is_empty() and game.world.visible and game.street_feed.id=="trinity_dash","Feed posts a run and returns to property.")
    # Advance along the actual race logic with ordered checkpoints in one controlled save.
    var cash:int=game.profile.balance
    for gate in game.street_feed.gates.duplicate():
        game.street_feed.tick(gate,3.2,game.profile)
    check(game.profile.balance==cash+360 and game.profile.street_wins.trinity_dash==1,"Race pays and awards trophy.")
    check(game.street_feed.arm("trinity_dash"),"Completed street race stays repeatable.")
    for gate in game.street_feed.gates.duplicate():
        game.street_feed.tick(gate,3.0,game.profile)
    check(game.profile.balance==cash+720,"Repeated street race pays again.")
    game.player.position=game.craft.position+Vector3(.36,.26,0.)
    game._interact()
    await visit(game,"prairie_house")
    if game.inside_home=="":
        quit(1)
        return
    await move_walk(game,game.home.position+IN.CASE)
    await action(game)
    await menu_button(game,"cup:trinity_dash")
    check(game.home.trophy_parts.find_child("Earned street cup",true,false)!=null,"Earned trophy visible in room.")
    await move_walk(game,game.home.position+IN.DISPLAY)
    await action(game)
    await menu_button(game,"display:kite")
    check(game.home.display_craft!=null and game.profile.craft=="yardbird","Second owned craft is shown without equipping it.")
    await menu_button(game,"close")
    await move_walk(game,game.home.position+IN.EXIT)
    await action(game)
    check(game.inside_home=="" and game.world.visible,"Exit returns to the actual street.")
    var check_save:=PROFILE.new(path)
    check(check_save.homes.size()==2 and check_save.homes.prairie_house.trophy=="trinity_dash" and check_save.homes.prairie_house.display=="kite" and check_save.homes.trinity_flat.upgrade and check_save.mods.drive==1 and check_save.street_wins.trinity_dash==2,"Full profile survived reload.")
    print("HOUSING_SMOKE: %s"%["FAIL" if failed else "PASS"])
    quit(int(failed))
