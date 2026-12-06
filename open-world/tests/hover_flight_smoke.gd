extends SceneTree
const TUNING := preload("res://scripts/world/hover_flight.gd")
const SAVE := preload("res://scripts/market/progress.gd")
var failed := false

func _initialize() -> void:
    run.call_deferred()

func check(ok:bool,msg:String) -> void:
    if not ok:
        failed=true
        push_error(msg)

func tap(idx:int,at:Vector2,down:bool) -> void:
    var ev:=InputEventScreenTouch.new()
    ev.index=idx
    ev.position=at
    ev.pressed=down
    root.push_input(ev,true)

func drag(idx:int,at:Vector2) -> void:
    var ev:=InputEventScreenDrag.new()
    ev.index=idx
    ev.position=at
    ev.relative=Vector2(61,0)
    root.push_input(ev,true)

func frames(n:int) -> void:
    for i in n:
        await physics_frame

func run() -> void:
    var dt:=1./60.
    for tier in TUNING.TUNING:
        var model:=TUNING.new()
        model.equip(tier)
        var height:=.65
        for i in 960:
            height+=model.step(height,0.,.65,true,false,false,dt)*dt
        var expected:=maxf(.65,model.ceiling)
        check(absf(height-expected)<.20,"Class ceiling must be enforced: "+tier+" at "+str(height))
        for i in 840:
            height+=model.step(height,0.,.65,false,true,false,dt)*dt
        check(not model.airborne and height<.84,"Landing resets state for "+tier)
    root.size=Vector2i(1280,720)
    var save := "user://flight-ownership-check-%d.cfg"%Time.get_ticks_usec()
    var reference:=SAVE.new(save)
    reference.earn(37)
    OS.set_environment("FOUNDRY_SAVE_PATH",save)
    change_scene_to_file("res://scenes/menu/LaunchMenu.tscn")
    var button:Button
    for i in 160:
        await process_frame
        if current_scene:
            button=current_scene.find_child("FlightLabButton",true,false) as Button
            if button and current_scene.enter_button and not current_scene.enter_button.disabled:
                break
    check(button!=null,"Flight Lab is present on the real menu")
    if not button:
        quit(1)
        return
    button.pressed.emit()
    var deadline:=Time.get_ticks_msec()+23000
    while Time.get_ticks_msec()<deadline:
        await process_frame
        if current_scene and current_scene.scene_file_path.ends_with("/Walkthrough.tscn"):
            break
        OS.delay_msec(1)
    var game:=current_scene
    check(game!=null and game.flight_lab and game.driving and game.profile.craft=="axiom_x4","Flight Lab boards a real Exotic loaner")
    if game==null or not game.driving:
        quit(1)
        return
    check(game.lift_pad.visible and game.lower_pad.visible and game._market_target().is_empty(),"Touch flight controls and isolated demo economy")
    var lift:Vector2=game.lift_pad.get_global_rect().get_center()
    var lower:Vector2=game.lower_pad.get_global_rect().get_center()
    var throttle:Vector2=game.throttle_pad.get_global_rect().get_center()
    var steer:Vector2=game.steer_pad.get_global_rect().get_center()
    var beginning:Vector3=game.craft.position
    var start_yaw:float=game.craft.rotation.y
    tap(1,lift,true)
    await frames(228)
    tap(1,lift,false)
    await frames(112)
    var at:Vector3=game.craft.position
    check(at.y-beginning.y>50. and game.flight.airborne,"Lift truly raises the collision body, not just the camera")
    var release_y:=at.y
    await frames(95)
    check(absf(game.craft.position.y-release_y)<.4,"Release holds altitude")
    tap(0,throttle,true)
    await frames(105)
    tap(2,steer,true)
    drag(2,steer+Vector2(58,0))
    await frames(44)
    var yaw:float=game.craft.rotation.y
    var angle:float=absf(game.craft_visual.rotation.z)
    check(angle>.14 and absf(yaw-start_yaw)>.15,"Air turn banks the visual, changes course and is responsive on touch")
    check(game.craft.position.distance_to(at)>20.,"Flight combines real travel with lift")
    tap(2,steer,false)
    tap(0,throttle,false)
    tap(3,game.brake_pad.get_global_rect().get_center(),true)
    await frames(54)
    tap(3,game.brake_pad.get_global_rect().get_center(),false)
    # Isolate the touchdown at the same known, open piece of highway.
    game.craft.position=Vector3(beginning.x,game.craft.position.y,beginning.z)
    game.craft.velocity=Vector3.ZERO
    game.speed=0.
    tap(1,lower,true)
    await frames(405)
    tap(1,lower,false)
    check(not game.flight.airborne and absf(game.craft.position.y-beginning.y)<.28,"Lower touches down on the road and switches to hover")
    var profile_check:=SAVE.new(save)
    check(profile_check.balance==37 and profile_check.craft=="yardbird","Loaner does not write to the player's progression")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(save))
    print("HOVER_FLIGHT_SMOKE: %s | climb %.2f m, bank %.1f degrees, touchdown %.2f m | all 7 tier limits"%[
        "FAIL" if failed else "PASS",release_y-beginning.y,rad_to_deg(angle),game.craft.position.y-beginning.y])
    quit(1 if failed else 0)
