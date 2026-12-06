extends SceneTree
const PLAN := preload("res://scripts/world/city_layout.gd")
var failed := false

func _initialize() -> void:
    run.call_deferred()

func touch(p: Vector2,down: bool) -> void:
    var a := InputEventScreenTouch.new()
    a.index=0
    a.position=p
    a.pressed=down
    root.push_input(a,true)

func run() -> void:
    root.size=Vector2i(1280,720)
    var save := "user://skyway-regression-%d.cfg"%Time.get_ticks_usec()
    OS.set_environment("FOUNDRY_SAVE_PATH",save)
    change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
    await process_frame
    await process_frame
    var game := current_scene
    game.player.position=Vector3(-1.45,.89,1.20)
    game._interact()
    await process_frame
    var button: Vector2=game.throttle_pad.get_global_rect().get_center()
    for data in [["yardbird",1.,0.,0.],["yardbird",-1.,0.,42.],["axiom_x4",1.,3.6,48.],["axiom_x4",-1.,-3.6,0.]]:
        var id: String=data[0]
        var direction: float=data[1]
        if id!=game.profile.craft:
            game.profile.earn(5000)
            game.profile.use_item(id,true)
            game._apply_craft()
        game.craft.position=Vector3(PLAN.SKYWAY_X+float(data[2]),.65,317. if direction>0. else 570.)
        game.craft.rotation.y=PI if direction>0. else 0.
        game.speed=float(data[3])
        game.craft.velocity=Vector3.ZERO
        touch(button,true)
        var high := 0.
        var arrived := false
        var bounces := 0
        var collider := ""
        for i in 820:
            await physics_frame
            high=maxf(high,game.craft.position.y)
            if game.craft.get_slide_collision_count()>0:
                bounces+=1
                var hit: KinematicCollision3D=game.craft.get_slide_collision(0)
                collider=str(hit.get_collider())
            if (game.craft.position.z-(556. if direction>0. else 333.))*direction>0.:
                arrived=true
                break
        touch(button,false)
        print("SKYWAY_TOUCH %s dir %d reached=%s z=%.2f high=%.2f collisions=%d %s"%[
            id,roundi(direction),arrived,game.craft.position.z,high,bounces,collider])
        if not arrived or high<14.3 or bounces>0:
            failed=true
            if "--stop-at-first" in OS.get_cmdline_user_args():
                break
    DirAccess.remove_absolute(ProjectSettings.globalize_path(save))
    print("SKYWAY_TOUCH_SMOKE: "+("FAIL" if failed else "PASS"))
    quit(1 if failed else 0)
