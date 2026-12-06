extends SceneTree
const P:=preload("res://scripts/world/metro_plan.gd")
var failed:=false
func _initialize()->void: run.call_deferred()
func tap(at:Vector2,down:bool)->void:
    var event:=InputEventScreenTouch.new()
    event.index=0
    event.position=at
    event.pressed=down
    root.push_input(event,true)
func run()->void:
    root.size=Vector2i(1280,720)
    var save:="user://metro-drive-%d.cfg"%Time.get_ticks_usec()
    OS.set_environment("FOUNDRY_SAVE_PATH",save)
    change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
    await process_frame
    await process_frame
    var game:=current_scene
    game.player.position=Vector3(-1.45,.89,1.2)
    game._interact()
    await process_frame
    var button:Vector2=game.throttle_pad.get_global_rect().get_center()
    for id:String in ["South Prairie Express","North Foundry Parkway"]:
        var route:=P.path(id,true)
        var start:=route[0]
        var at:=Vector3(start.x,0.,start.y)
        game.craft.position=at+Vector3.UP*(.65+game.world.elevation(at))
        game.craft.velocity=Vector3.ZERO
        game.speed=0.
        tap(button,true)
        var arrived:=false
        for i in range(1,route.size(),2):
            var goal:=route[i]
            var ticks:=0
            while ticks<260:
                var now:=Vector2(game.craft.position.x,game.craft.position.z)
                if now.distance_to(goal)<5.:
                    arrived=true
                    break
                arrived=false
                var dir:=now.direction_to(goal)
                game.craft.rotation.y=atan2(-dir.x,-dir.y)
                ticks+=1
                await physics_frame
            if not arrived:
                failed=true
                push_error(id+" blocked at "+str(game.craft.position)+" toward "+str(goal))
                break
        tap(button,false)
        await physics_frame
        print("METRO_TOUCH %s arrived=%s position=%s peak_tiles=%s"%[id,arrived,game.craft.position,game.world.region.metro.peak])
    print("METRO_DRIVE_SMOKE: "+("FAIL" if failed else "PASS"))
    quit(1 if failed else 0)
