extends "res://tests/country_world_drive_smoke.gd"
func run()->void:
    root.size=Vector2i(1280,720)
    set_meta("nfr_graphics_test","west_hollow_fronts")
    change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
    await process_frame
    await process_frame
    var game:=current_scene
    assert(game.west_hollow_fronts and game.driving, "Tour must be a driving branch.")
    var button:Vector2=game.throttle_pad.get_global_rect().get_center()
    for route:String in ["West Hollow County Lane","Prairie Orchard Way","Elm Orchard Cutoff"]:
        var row:=P.path(route,true)
        await drive(game,button,row,route,20.)
    var m:Node3D=game.world.region.metro
    for i in range(2):
        var pt:Vector2=Vector2(-4315,2573) if i==0 else Vector2(-4337,2790)
        for j in range(51): game.world.update_streaming(Vector3(pt.x,19.,pt.y),Vector3.ZERO)
        var chosen:Dictionary={}
        var closest:=INF
        for host:Node3D in m.residents.values():
            for lane:Dictionary in host.get_meta("rural_lanes",[]):
                if lane.get("route","")!="West Hollow County Lane":continue
                var dist:=pt.distance_to(lane.site)
                if dist<closest: chosen=lane;closest=dist
        if chosen.is_empty() or closest>140.:
            failed=true;push_error("No reachable roadfront sample.")
        else:
            var section:PackedVector2Array=chosen.line
            var target:Vector2=chosen.road
            # Centre of the road, mouth, full driveway, then its parking end.
            section.insert(0,target)
            await drive(game,button,section,"West Hollow private drive "+str(i+1),8.8)
    print("ROADFRONTS_DRIVE_SMOKE: ", "FAIL" if failed else "PASS")
    quit(int(failed))
