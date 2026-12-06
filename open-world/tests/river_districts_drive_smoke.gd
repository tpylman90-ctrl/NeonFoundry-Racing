extends "res://tests/country_world_drive_smoke.gd"

func run()->void:
    root.size=Vector2i(1280,720)
    set_meta("nfr_graphics_test","river_tour")
    change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
    await process_frame
    await process_frame
    var game:=current_scene
    if not game.river_tour or not game.driving or game.profile.craft!="axiom_x4" or absf(game.craft.position.x+755.)>5.:
        failed=true
        push_error("River Tour spawns an isolated loaner by the river.")
    var button:Vector2=game.throttle_pad.get_global_rect().get_center()
    var crossing:=PackedVector2Array()
    for x in range(-755,-470,9):
        crossing.append(Vector2(x,2900.))
    await drive(game,button,crossing,"Trinity River bridge eastbound")
    crossing.reverse()
    await drive(game,button,crossing,"Trinity River bridge westbound")
    for id:String in ["Willowbank Road","Cottonwood Lane","Eastbank Neighborhood Way","Mill Creek Village Lane"]:
        var line:=P.path(id,true)
        await drive(game,button,line,id,18.)
    print("RIVER_DISTRICTS_DRIVE_SMOKE: %s"%["FAIL" if failed else "PASS"])
    quit(int(failed))
