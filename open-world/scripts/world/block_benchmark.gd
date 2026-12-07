extends Node
## Self-driving A/B on the actual Trinity route. Uses the same in-place reset
## for both passes. Sampling excludes loading and the parked settle interval.
enum State { IDLE, PREPARING, DRIVING, RESULTS }
const LAP := preload("res://scripts/world/benchmark_lap_path.gd")
var lap := LAP.new()
var contacts := 0
var state := State.IDLE
var game: Node
var passes: Array[Dictionary] = []
var generation := 0
var run_time := 0.0
var last_frame := -1
var sample_timer := 0.0
var times := PackedFloat32Array()
var draws := PackedInt32Array()
var progress: Label
var cancel_button: Button
var results: ColorRect
var grid: GridContainer
var subtitle: Label
var copy_button: Button
var retry_button: Button
var menu_button: Button
var report_text := ""

func start(session: Node) -> void:
	game = session
	game.display.hide()
	_create_ui()
	run.call_deferred()

func run() -> void:
	if state==State.PREPARING or state==State.DRIVING: return
	generation += 1
	var token := generation
	passes.clear()
	results.hide()
	progress.show()
	cancel_button.show()
	state = State.PREPARING
	while game.route_reset_active:
		await get_tree().process_frame
		if token != generation: return
	var metro: Node = game.world.region.metro
	metro.set_depot_staged(true,true,true)
	metro.set_adaptive_detail(true,0.0,false)
	game.near_shadow_range = true
	game._set_look(false)
	if not game.world.urban_visible: game.world.set_urban_visible(true)
	for merged: bool in [false,true]:
		state = State.PREPARING
		var title := "2/2 · Merged" if merged else "1/2 · Original"
		progress.text = title+" · Preparing the route…"
		game.auto_benchmark_throttle = false
		game.feed_next_direction = 1
		game.merge_blocks_requested = merged
		game._restart_stream_route(true)
		while game.route_reset_active:
			await get_tree().process_frame
			if token != generation: return
		if not metro.lab_window_ready() or (merged and metro.mounted_block_pages == 0):
			abort("The test route did not load correctly.")
			return
		await get_tree().create_timer(0.75).timeout
		if token != generation: return
		lap.reset()
		contacts = 0
		times.clear()
		draws.clear()
		last_frame = -1
		sample_timer = 0.0
		run_time = 0.0
		progress.text = title+" · Corner 0/4 · 0%"
		state = State.DRIVING
		game.auto_benchmark_throttle = true
		while not lap.finished and run_time < 70.0 and lap.worst_cross_track < 13.0:
			await get_tree().process_frame
			if token != generation: return
		game.auto_benchmark_throttle = false
		game.craft.velocity = Vector3.ZERO
		game.speed = 0.0
		if not lap.finished or times.size()<120 or contacts>0:
			abort("The automatic lap did not finish cleanly. Try again.")
			return
		if not _finish_pass(merged,metro):
			abort("The block modes were not loaded as expected.")
			return
	_show_results("Trinity · Four-corner lap · Baked · Near shadows · Adaptive")

func lap_start() -> Vector2: return LAP.START
func lap_center() -> Vector2: return LAP.CENTER

func drive_control(at: Vector3, heading: Vector3, speed: float) -> Vector2:
	contacts += game.craft.get_slide_collision_count()
	return lap.control(at,heading,speed)

func _process(delta: float) -> void:
	if state != State.DRIVING: return
	run_time += delta
	var now := Time.get_ticks_usec()
	var moving := absf(game.speed)>=3.0 or not times.is_empty()
	if moving and last_frame>=0: times.append(float(now-last_frame)/1000.0)
	last_frame = now if moving else -1
	sample_timer += delta
	if sample_timer >= 0.25:
		sample_timer = 0.0
		var percent := clampi(roundi(100.0*lap.progress/lap.length()),0,100)
		progress.text = ("1/2 · Original" if passes.is_empty() else "2/2 · Merged")+" · Corner %d/4 · %d%%" % [lap.corners_done(),percent]
		if moving: draws.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))

func _finish_pass(merged: bool, metro: Node) -> bool:
	if (metro.mounted_block_pages>0) != merged: return false
	var total := 0.0
	var hitches := 0
	for value: float in times:
		total+=value
		hitches+=int(value>=33.0)
	times.sort()
	draws.sort()
	var flight: bool = game.flight.airborne
	if flight: return false
	passes.append({"mode":"Merged" if merged else "Original","samples":times.size(),
		"fps":1000.0*times.size()/maxf(0.001,total),"p95":times[ceili(times.size()*0.95)-1],
		"p99":times[ceili(times.size()*0.99)-1],"worst":times[-1],"hitches":hitches,
		"draw_calls":draws[floori(draws.size()/2.0)] if not draws.is_empty() else 0,
		"merged":metro.mounted_block_pages,"corners":lap.corners_done(),"contacts":contacts,
		"max_tracking_error_m":lap.worst_cross_track,"lap_seconds":run_time})
	return true

func abort(reason: String) -> void:
	if state!=State.DRIVING and state!=State.PREPARING: return
	generation += 1
	game.auto_benchmark_throttle = false
	game.craft.velocity = Vector3.ZERO
	game.speed = 0.0
	passes.clear()
	_show_results(reason)

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		if is_instance_valid(game): abort("The app lost focus. Run again for a clean comparison.")

func consume(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			for button in [cancel_button,retry_button,copy_button,menu_button]:
				if button == null or not button.is_visible_in_tree() or button.disabled: continue
				if button.get_global_rect().has_point(event.position):
					button.pressed.emit()
					break
		return true
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_ESCAPE:
		if state==State.RESULTS:
			_back_to_menu()
		else:
			abort("Test cancelled.")
		return true
	return false

func _label(text_: String, size_: int) -> Label:
	var label := Label.new()
	label.text = text_
	label.add_theme_font_size_override("font_size",size_)
	return label

func _button(text_: String) -> Button:
	var button := Button.new()
	button.text = text_
	button.custom_minimum_size = Vector2(145,47)
	button.add_theme_font_size_override("font_size",19)
	return button

func _create_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 6
	add_child(layer)
	var bar := PanelContainer.new()
	var bar_style := StyleBoxFlat.new()
	bar_style.bg_color=Color(0.026,0.04,0.065,0.92)
	bar.add_theme_stylebox_override("panel",bar_style)
	layer.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left=20
	bar.offset_top=18
	bar.offset_right=-20
	bar.offset_bottom=69
	var row := HBoxContainer.new()
	bar.add_child(row)
	progress = _label("Block Benchmark · Starting…",23)
	progress.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(progress)
	cancel_button=_button("Cancel")
	cancel_button.pressed.connect(func(): abort("Test cancelled."))
	row.add_child(cancel_button)
	results=ColorRect.new()
	results.color=Color(0.02,0.032,0.052,0.97)
	layer.add_child(results)
	results.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	results.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",12)
	center.add_child(stack)
	var heading := _label("Block Benchmark",36)
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(heading)
	subtitle=_label("",18)
	subtitle.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(subtitle)
	grid=GridContainer.new()
	grid.columns=3
	grid.add_theme_constant_override("h_separation",30)
	grid.add_theme_constant_override("v_separation",6)
	stack.add_child(grid)
	var controls := HBoxContainer.new()
	controls.alignment=BoxContainer.ALIGNMENT_CENTER
	controls.add_theme_constant_override("separation",12)
	stack.add_child(controls)
	menu_button=_button("Back to Menu")
	menu_button.pressed.connect(_back_to_menu)
	controls.add_child(menu_button)
	retry_button=_button("Run Again")
	retry_button.pressed.connect(func(): run.call_deferred())
	controls.add_child(retry_button)
	copy_button=_button("Copy Results")
	copy_button.pressed.connect(func():
		DisplayServer.clipboard_set(report_text)
		copy_button.text="Copied")
	controls.add_child(copy_button)
	results.hide()

func _back_to_menu() -> void:
	if menu_button.disabled: return
	menu_button.disabled = true
	retry_button.disabled = true
	if game.route_reset_active: subtitle.text = "Returning to menu…"
	while game.route_reset_active: await get_tree().process_frame
	game._return_to_garage.call_deferred()

func _show_results(message: String) -> void:
	state=State.RESULTS
	progress.hide()
	cancel_button.hide()
	subtitle.text=message
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	copy_button.visible=passes.size()==2
	copy_button.text="Copy Results"
	report_text=""
	if passes.size()==2:
		var rows: Array = [
			["TRINITY BLOCK LAP","Original","Merged"],
			["Average FPS","%.1f"%passes[0].fps,"%.1f"%passes[1].fps],
			["95th-percentile frame","%.1f ms"%passes[0].p95,"%.1f ms"%passes[1].p95],
			["99th-percentile frame","%.1f ms"%passes[0].p99,"%.1f ms"%passes[1].p99],
			["Worst frame","%.1f ms"%passes[0].worst,"%.1f ms"%passes[1].worst],
			["Frames 33 ms or slower",str(passes[0].hitches),str(passes[1].hitches)],
			["Typical draw calls",str(passes[0].draw_calls),str(passes[1].draw_calls)],
			["Merged blocks loaded",str(passes[0].merged),str(passes[1].merged)]]
		for values: Array in rows:
			for i in values.size():
				var label := _label(values[i],22)
				label.custom_minimum_size.x=280 if i==0 else 148
				label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT if i==0 else HORIZONTAL_ALIGNMENT_CENTER
				grid.add_child(label)
			report_text+="%s | %s | %s\n" % [values[0],values[1],values[2]]
	results.show()
