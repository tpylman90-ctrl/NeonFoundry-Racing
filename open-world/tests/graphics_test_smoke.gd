extends SceneTree
func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    root.size=Vector2i(1280,720)
    change_scene_to_file("res://scenes/menu/LaunchMenu.tscn")
    var baseline := "--baseline" in OS.get_cmdline_user_args()
    var plain := "--plain" in OS.get_cmdline_user_args()
    var button_name := "GraphicsBaselineButton" if baseline else ("GraphicsDetailOffButton" if plain else "GraphicsTestButton")
    var button: Button
    for i in 150:
        await process_frame
        if current_scene:
            button=current_scene.find_child(button_name,true,false) as Button
        if button and not button.disabled:
            break
    if not button or button.disabled:
        push_error("No graphics test menu option")
        quit(1)
        return
    button.pressed.emit()
    var sample: Node
    var deadline := Time.get_ticks_msec()+22000
    while sample==null and Time.get_ticks_msec()<deadline:
        await process_frame
        if current_scene:
            sample=current_scene.get_node_or_null("GraphicsTest")
        if sample==null:
            OS.delay_msec(1) # Allow the real threaded loader to catch up to fixed time.
    for i in 3000:
        if sample==null or sample.finished:
            break
        await process_frame
    var valid: bool=sample!=null and sample.finished and sample.samples.size()>150 and sample.report.text.contains("p95") and sample.report.text.contains("Night" if baseline else "Daylight") and sample.session.dusk_on==baseline and sample.session.world.built_form_enabled==not plain
    print("GRAPHICS_TEST_SMOKE: "+("PASS" if valid else "FAIL"))
    quit(0 if valid else 1)
