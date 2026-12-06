extends SceneTree
var failed:=false
func _initialize()->void: run.call_deferred()
func touch(at:Vector2,down:bool)->void:
    var event:=InputEventScreenTouch.new()
    event.index=0
    event.position=at
    event.pressed=down
    root.push_input(event,true)

func drive(game:Node,button:Vector2,lane:Dictionary,tag:String)->void:
    var line:PackedVector2Array=lane.line
    var p:=Vector3(line[0].x,0.,line[0].y)
    var dir:=line[0].direction_to(line[1])
    game.craft.position=p+Vector3.UP*(.65+game.world.elevation(p))
    game.craft.rotation.y=atan2(-dir.x,-dir.y)
    game.craft.velocity=Vector3.ZERO
    game.speed=0.
    touch(button,true)
    var final_gap:=INF
    for j in range(1,line.size()):
        var ticks:=0
        while ticks<140:
            var now:=Vector2(game.craft.position.x,game.craft.position.z)
            final_gap=now.distance_to(line[j])
            if final_gap<.96: break
            dir=now.direction_to(line[j])
            game.craft.rotation.y=atan2(-dir.x,-dir.y)
            ticks+=1
            await physics_frame
        if final_gap>=.96:
            failed=true
            push_error(tag+" stalled at "+str(game.craft.position))
            break
    touch(button,false)
    await physics_frame
    print("COUNTRY_TOUCH %s %s | road entry %s | building %s | end gap %.2f m"%[tag,"PASS" if final_gap<.96 else "FAIL",lane.entry,lane.site,final_gap])

func run()->void:
    root.size=Vector2i(1280,720)
    OS.set_environment("FOUNDRY_SAVE_PATH","user://country-touch-%d.cfg"%Time.get_ticks_usec())
    change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
    await process_frame
    await process_frame
    var game:=current_scene
    game.player.position=Vector3(-1.45,.89,1.2)
    game._interact()
    await process_frame
    var button:Vector2=game.throttle_pad.get_global_rect().get_center()
    var legacy:Array=game.world.region.regional_lanes
    var cedar:Dictionary={}
    for lane in legacy:
        if lane.site.y<550. and lane.entry.distance_to(lane.site)>30.:
            cedar=lane
            break
    var metro:Node3D=game.world.region.metro
    var prairie:Dictionary={}
    var k:=Vector2i(-18,11)
    for i in 55:
        game.world.update_streaming(Vector3(-4450,12,2900),Vector3.ZERO)
    if metro.residents.has(k):
        for lane in metro.residents[k].get_meta("rural_lanes",[]):
            if lane.entry.distance_to(lane.site)>55.:
                prairie=lane
                break
    if cedar.is_empty() or prairie.is_empty():
        push_error("Missing Cedar or Prairie drive sample.")
        quit(1)
        return
    await drive(game,button,cedar,"Cedar Ward")
    await drive(game,button,prairie,"Prairie Colonies")
    print("RURAL_LANE_DRIVE_SMOKE: %s"%["FAIL" if failed else "PASS"])
    quit(int(failed))
