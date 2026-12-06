extends SceneTree
const P:=preload("res://scripts/world/metro_plan.gd")
const REGION:=preload("res://scripts/world/region_plan.gd")
var failed:=false
func _initialize()->void: run.call_deferred()
func touch(at:Vector2,down:bool)->void:
    var event:=InputEventScreenTouch.new()
    event.index=0
    event.position=at
    event.pressed=down
    root.push_input(event,true)
func drive(game:Node,button:Vector2,line:PackedVector2Array,tag:String,cap:float=16.0)->void:
    var p:=Vector3(line[0].x,0.,line[0].y)
    var dir:=line[0].direction_to(line[1])
    game.craft.position=p+Vector3.UP*(.65+game.world.elevation(p))
    game.craft.rotation.y=atan2(-dir.x,-dir.y)
    game.craft.velocity=Vector3.ZERO
    game.speed=0.
    var pressed:=false
    var final_gap:=INF
    var max_grade:=0.
    var result:=true
    var wall_hits:=0
    for j in range(1,line.size()):
        var ticks:=0
        var q:=line[j]
        var prev:=line[j-1]
        var rise:float=game.world.elevation(Vector3(q.x,0.,q.y))-game.world.elevation(Vector3(prev.x,0.,prev.y))
        max_grade=maxf(max_grade,absf(rise)/maxf(.01,q.distance_to(prev)))
        while ticks<165:
            var now:=Vector2(game.craft.position.x,game.craft.position.z)
            final_gap=now.distance_to(q)
            if final_gap<1.15: break
            var release:bool=game.speed>cap
            if release==pressed:
                pressed=not release
                touch(button,pressed)
            dir=now.direction_to(q)
            game.craft.rotation.y=atan2(-dir.x,-dir.y)
            ticks+=1
            await physics_frame
            for i in game.craft.get_slide_collision_count():
                if absf(game.craft.get_slide_collision(i).get_normal().y)<.55:
                    wall_hits+=1
        if final_gap>=1.15:
            result=false
            failed=true
            push_error(tag+" stalled at "+str(game.craft.position)+" goal "+str(q))
            break
    if pressed: touch(button,false)
    await physics_frame
    print("COUNTRY_DRIVE %s %s | %d points | p=%.2f | grade=%.1f%% | side contacts=%d"%[tag,"PASS" if result else "FAIL",line.size(),final_gap,max_grade*100.,wall_hits])
    if wall_hits>4:
        failed=true
        push_error(tag+" touched solid scenery.")
func run()->void:
    root.size=Vector2i(1280,720)
    OS.set_environment("FOUNDRY_SAVE_PATH","user://country-world-test-%d.cfg"%Time.get_ticks_usec())
    set_meta("nfr_graphics_test","country_tour")
    change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
    await process_frame
    await process_frame
    var game:=current_scene
    if not game.country_tour or not game.driving or not game.profile.craft=="yardbird" or game.craft.position.x>-4600.:
        failed=true
        push_error("Country Tour must start with an isolated Yardbird by Hollow Creek.")
    var button:Vector2=game.throttle_pad.get_global_rect().get_center()
    for park in P.TRAILER_PARKS:
        var stem:=P.path(park.entry,true)
        var route:=P.path(park.loop,true)
        for j in range(1,route.size()):stem.append(route[j])
        await drive(game,button,stem,park.name,16.)
    for access in game.world.region.metro.destination_lanes:
        await drive(game,button,access.line,access.name,11.5)
    for name_ in ["Juniper Lookout Access","Crown School Lane"]:
        await drive(game,button,REGION.path(name_),name_,13.)
    print("COUNTRY_WORLD_DRIVE_SMOKE: %s"%["FAIL" if failed else "PASS"])
    quit(int(failed))
