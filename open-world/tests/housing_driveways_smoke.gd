extends SceneTree
const H:=preload("res://scripts/housing/home_catalog.gd")
var failed:=false
func _initialize()->void: run.call_deferred()
func touch(point:Vector2,down:=true)->void:
    var e:=InputEventScreenTouch.new()
    e.position=point
    e.index=0
    e.pressed=down
    root.push_input(e,true)
func run()->void:
    root.size=Vector2i(1280,720)
    OS.set_environment("FOUNDRY_SAVE_PATH","user://homes-driveway-%d.cfg"%Time.get_ticks_usec())
    change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
    await process_frame
    await process_frame
    var g:=current_scene
    g.player.position=Vector3(-1.45,.89,1.2)
    g._interact()
    await process_frame
    for id:String in H.HOMES:
        var d:Dictionary=H.HOMES[id]
        var p:Vector2=d.road+d.front*8.
        var bay:Vector2=d.bay
        var at:=Vector3(p.x,0,p.y)
        g.craft.position=at+Vector3.UP*(g.world.elevation(at)+.65)
        g.craft.velocity=Vector3.ZERO
        g.speed=0.
        for j in 55:g.world.update_streaming(at,Vector3.ZERO)
        var throttle:Vector2=g.throttle_pad.get_global_rect().get_center()
        var on:=false
        var r:=INF
        var hit:=0
        for j in 500:
            var craft_at:=Vector2(g.craft.position.x,g.craft.position.z)
            r=craft_at.distance_to(bay)
            if r<.86: break
            var release:bool=g.speed>6.2
            if release==on:
                on=not release
                touch(throttle,on)
            var dir:=craft_at.direction_to(bay)
            g.craft.rotation.y=atan2(-dir.x,-dir.y)
            await physics_frame
            for i in g.craft.get_slide_collision_count():
                if absf(g.craft.get_slide_collision(i).get_normal().y)<.5: hit+=1
        if on: touch(throttle,false)
        failed=failed or r>=.86 or hit>0
        print("HOME_DRIVEWAY %s | road-to-pad gap=%.2f | side contacts=%d"%[id,r,hit])
    print("HOUSING_DRIVEWAYS_SMOKE: %s"%["FAIL" if failed else "PASS"])
    quit(int(failed))
