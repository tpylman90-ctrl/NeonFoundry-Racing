extends Node
## Repeatable phone workload: v-sync, resolution and art remain the same.
const PROFILE := preload("res://scripts/market/progress.gd")
const MENU := "res://scenes/menu/LaunchMenu.tscn"
const WARM := 3.
const SECONDS := 24.
const PACE := 39.
const ROAD := [Vector2(0,28),Vector2(0,348),Vector2(-355,348),Vector2(-355,570)]
var session: Node3D
var phase := 0.
var samples: Array[float]=[]
var previous := 0
var report := Label.new()
var finished := false
var look_label := "Night"

func configure(game: Node3D, daylight: bool = false, details: bool = true) -> void:
    session=game
    look_label=("Daylight" if daylight else "Night")+" / "+("Streetscape" if details else "v33 Baseline")
    session.set_physics_process(false)
    session.set_process(false)
    session.set_process_input(false)
    session.profile=PROFILE.new("user://display_test_no_write.cfg")
    session._apply_craft()
    session.furniture.update_placements(session.profile)
    session.display.hide()
    session.walk_controls.set_process_input(false)
    session.walk_controls.hide()
    session.get_node("Controls").hide()
    session.player.set_physics_process(false)
    session.player.set_process_unhandled_input(false)
    session.player.hide()
    session.chase.make_current()
    session.minimap.hide()
    var hud := CanvasLayer.new()
    hud.layer=12
    add_child(hud)
    var backing := ColorRect.new()
    backing.color=Color("#11202adc")
    backing.position=Vector2(20,19)
    backing.size=Vector2(795,87)
    backing.mouse_filter=Control.MOUSE_FILTER_IGNORE
    hud.add_child(backing)
    report.position=Vector2(38,31)
    report.add_theme_font_size_override("font_size",19)
    hud.add_child(report)
    var leave := Button.new()
    leave.text="Back to menu"
    leave.custom_minimum_size=Vector2(162,47)
    leave.position=Vector2(950,22)
    leave.pressed.connect(func(): get_tree().change_scene_to_file(MENU))
    hud.add_child(leave)
    _physics_process(0.)

func _location(m: float) -> Vector2:
    for i in range(1,ROAD.size()):
        var a: Vector2=ROAD[i-1]
        var b: Vector2=ROAD[i]
        var length := a.distance_to(b)
        if m<length:
            return a.lerp(b,m/maxf(.01,length))
        m-=length
    return ROAD.back()

func _physics_process(delta: float) -> void:
    if session==null or finished:
        return
    phase+=delta
    var m := phase*PACE
    var at := _location(m)
    var ahead := _location(m+2.0)
    var dir := (ahead-_location(maxf(0.,m-1.8))).normalized()
    if dir.length_squared()<.5:
        dir=Vector2(0,1)
    var p := Vector3(at.x,0,at.y)
    var h: float=session.world.elevation(p)
    session.craft.position=Vector3(at.x,.65+h,at.y)
    session.craft.rotation.y=atan2(-dir.x,-dir.y)
    session.world.update_streaming(p,Vector3(dir.x,0,dir.y)*PACE)
    session.mood.set_craft_at(session.craft.position,session.craft.rotation.y,h)
    session._sync_garage_lights()

func _process(_delta: float) -> void:
    if session==null or finished:
        return
    var now := Time.get_ticks_usec()
    if phase>=WARM and previous>0:
        samples.append((now-previous)/1000.)
    previous=now
    var method := RenderingServer.get_current_rendering_method()
    var driver := RenderingServer.get_current_rendering_driver_name()
    var renderer := "Mobile / "+driver.capitalize() if method=="mobile" else ("Compatibility / OpenGL" if method=="gl_compatibility" else method)
    renderer += "  |  " + look_label
    if phase<WARM+SECONDS:
        report.text="GRAPHICS TEST  |  %s\n%s" % [renderer,"Warming up…" if phase<WARM else "%d/%d s  ·  Press Row → Exchange Skyway"%[int(phase-WARM),int(SECONDS)]]
        return
    finished=true
    # Show a matched photo pose only after timing is complete.
    session.craft.position=Vector3(-.9,.65,275.0)
    session.craft.rotation.y=PI
    session.world.update_streaming(session.craft.position,Vector3(0,0,PACE))
    session.mood.set_craft_at(session.craft.position,PI,0.)
    if samples.is_empty():
        report.text="Graphics test interrupted. Please retry."
        return
    var total: float=samples.reduce(func(sum,x):return sum+x,0.)
    var fps := float(samples.size())/(total*.001)
    samples.sort()
    var median := samples[ceili(samples.size()*.50)-1]
    var p95 := samples[ceili(samples.size()*.95)-1]
    var refresh := DisplayServer.screen_get_refresh_rate()
    var cap := str(Engine.max_fps) if Engine.max_fps>0 else "uncapped"
    report.text="GRAPHICS TEST  |  %s\n%.1f FPS avg  ·  p50 %.1f ms  ·  p95 %.1f ms  ·  %.0f Hz  ·  %s"%[renderer,fps,median,p95,refresh,cap]
    print("NFR_RENDER_TEST ",report.text.replace("\n"," | "))
