extends SceneTree
const H:=preload("res://scripts/housing/home_catalog.gd")
var failed:=false
func _initialize()->void: run.call_deferred()
func touch(q:Vector2,down:=true)->void:
    var e:=InputEventScreenTouch.new()
    e.position=q
    e.index=0
    e.pressed=down
    root.push_input(e,true)
func check(ok:bool,label:String)->void:
    if not ok:
        failed=true
        push_error(label)

func drive_race(game:Node,id:String)->void:
    var line:=H.route(id)
    var p:=Vector3(line[0].x,0,line[0].y)
    game.craft.position=p+Vector3.UP*(game.world.elevation(p)+.65)
    game.craft.velocity=Vector3.ZERO
    game.speed=0.
    for k in 48: game.world.update_streaming(p,Vector3.ZERO)
    await process_frame
    await process_frame
    check(game._market_target()=="home:race:"+id,"Street run starts at a map address, without a deed.")
    var start:=game.market_button.get_global_rect().get_center() as Vector2
    var button:=game.throttle_pad.get_global_rect().get_center() as Vector2
    var money:int=game.profile.balance
    touch(start)
    touch(start,false)
    await physics_frame
    check(game.street_feed.id==id,"Street sprint armed from touchscreen.")
    var pressed:=false
    var walls:=0
    for i in range(1,line.size()):
        var ticks:=0
        while ticks<230:
            var now:=Vector2(game.craft.position.x,game.craft.position.z)
            if now.distance_to(line[i])<4.2: break
            var release:bool=game.speed>33.
            if release==pressed:
                pressed=not release
                touch(button,pressed)
            var dir:=now.direction_to(line[i])
            game.craft.rotation.y=atan2(-dir.x,-dir.y)
            ticks+=1
            await physics_frame
            for j in game.craft.get_slide_collision_count():
                if absf(game.craft.get_slide_collision(j).get_normal().y)<.55: walls+=1
        if ticks>=230:
            check(false,id+" stalled at "+str(game.craft.position))
            break
    if pressed: touch(button,false)
    await physics_frame
    check(game.street_feed.id.is_empty() and game.profile.balance==money+int(H.RACES[id].reward),"Completed run pays and clears its map marker.")
    check(walls==0,"No walls on race lane.")
    print("STREET_ROUTE %s | %.2fs | +%d CR | side contacts=%d"%[id,game.profile.street_times.get(id,0.),game.profile.balance-money,walls])
func run()->void:
    root.size=Vector2i(1280,720)
    OS.set_environment("FOUNDRY_SAVE_PATH","user://streets-smoke-%d.cfg"%Time.get_ticks_usec())
    change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
    await process_frame
    await process_frame
    var game:=current_scene
    game.player.position=Vector3(-1.45,.89,1.2)
    game._interact()
    await process_frame
    await drive_race(game,"trinity_dash")
    await drive_race(game,"prairie_run")
    print("STREET_RACE_DRIVE_SMOKE: %s"%["FAIL" if failed else "PASS"])
    quit(int(failed))
