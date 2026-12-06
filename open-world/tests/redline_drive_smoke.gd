extends SceneTree
const P := preload("res://scripts/world/region_plan.gd")
const PROFILE := preload("res://scripts/market/progress.gd")

func _initialize() -> void:
    run.call_deferred()

func touch(index: int,p: Vector2,press: bool) -> void:
    var a := InputEventScreenTouch.new()
    a.index=index
    a.pressed=press
    a.position=p
    root.push_input(a,true)

func run() -> void:
    root.size=Vector2i(1280,720)
    var save := "user://redline-integration-%d.cfg"%Time.get_ticks_usec()
    OS.set_environment("FOUNDRY_SAVE_PATH",save)
    change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
    await process_frame
    await process_frame
    var game := current_scene
    game.player.position=Vector3(-1.45,.89,1.20)
    game._interact()
    await process_frame
    var start := Vector3(P.START.x,.65+P.elevation(P.START),P.START.y)
    game.craft.position=start
    await physics_frame
    await process_frame
    game._refresh_market_hud()
    var button: Vector2=game.market_button.get_global_rect().get_center()
    touch(0,button,true)
    touch(0,button,false)
    if not game.trial.running:
        push_error("Touch did not start the Redline time trial")
        quit(1)
        return
    # Automated waypoint steering; acceleration and movement use the shipping touch/physics path.
    var throttle: Vector2=game.throttle_pad.get_global_rect().get_center()
    touch(0,throttle,true)
    var path := P.path("Redline Park Circuit")
    for i in range(1,path.size()):
        var target := path[i]
        var reached := false
        for tick in range(480):
            var now := Vector2(game.craft.position.x,game.craft.position.z)
            if now.distance_to(target)<1.8:
                reached=true
                break
            var dir := (target-now).normalized()
            game.craft.rotation.y=atan2(-dir.x,-dir.y)
            await physics_frame
        if not reached:
            push_error("Craft hit a road obstruction en route to %s"%target)
            quit(1)
            return
    touch(0,throttle,false)
    var saved := PROFILE.new(save)
    DirAccess.remove_absolute(ProjectSettings.globalize_path(save))
    if game.trial.running or saved.redline_best<=0. or game.throttle_finger>=0:
        push_error("Full touch lap missed a gate or failed to save")
        quit(1)
        return
    print("REDLINE_DRIVE_SMOKE: PASS | touch start, throttle, full physics lap and saved %.2f s"%saved.redline_best)
    quit()
