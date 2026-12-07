extends SceneTree
const FRONT := "res://scenes/menu/LaunchMenu.tscn"
const GARAGE := "res://scenes/garage/Walkthrough.tscn"
var failures := 0

func _initialize() -> void: run.call_deferred()
func check(ok: bool, msg: String) -> void:
	if ok: return
	failures += 1
	push_error(msg)

func wait_for_scene(path: String) -> Node:
	for j in 3000:
		if is_instance_valid(current_scene) and current_scene.scene_file_path==path: return current_scene
		OS.delay_msec(1)
		await process_frame
	return null

func run() -> void:
	root.size = Vector2i(1152,648)
	change_scene_to_file(FRONT)
	var menu := await wait_for_scene(FRONT)
	if menu == null:
		check(false,"Main menu did not load");quit(1);return
	for j in 80: await process_frame
	check(menu.block_benchmark_button.visible and not menu.block_benchmark_button.disabled,"Main menu test button unavailable")
	check(menu.block_benchmark_button.get_global_rect().end.x<=root.size.x,"Benchmark button does not fit")
	menu.block_benchmark_button.pressed.emit()
	var play := await wait_for_scene(GARAGE)
	if play == null:
		check(false,"Benchmark did not launch");quit(1);return
	for j in 3: await process_frame
	var bench: Node = play.get_node_or_null("BlockBenchmark")
	if bench == null:
		check(false,"No automatic benchmark controller");quit(1);return
	var state_at_start: int = bench.state
	var identity := play.get_instance_id()
	for j in 8000:
		if not is_instance_valid(bench) or bench.state==bench.State.RESULTS: break
		OS.delay_msec(1)
		await process_frame
	if not is_instance_valid(bench):
		check(false,"Automatic benchmark unexpectedly exited");quit(1);return
	check(state_at_start==bench.State.PREPARING or state_at_start==bench.State.DRIVING,"Menu option did not auto-start")
	check(current_scene.get_instance_id()==identity,"Both passes didn't stay in the same drive session")
	check(bench.state==bench.State.RESULTS and bench.results.visible and not bench.cancel_button.visible,"Results did not appear")
	check(bench.passes.size()==2 and not play.auto_benchmark_throttle,"Both passes did not complete: "+bench.subtitle.text)
	if bench.passes.size()==2:
		check(bench.passes[0].mode=="Original" and bench.passes[0].merged==0,"Original pass used the wrong mode")
		check(bench.passes[1].mode=="Merged" and bench.passes[1].merged>0,"Merged pass used the wrong mode")
		check(bench.passes[0].samples>500 and bench.passes[1].samples>500,"Sampling ended early")
		for row: Dictionary in bench.passes:
			check(row.corners==4 and row.contacts==0 and row.max_tracking_error_m<8.0,"Automatic lap missed a corner or left the road")
		check(absf(bench.passes[0].lap_seconds-bench.passes[1].lap_seconds)<1.0,"The two modes did not drive equivalent laps")
		print("LAP_PHYSICS ",JSON.stringify(bench.passes.map(func(row: Dictionary):return {"mode":row.mode,"corners":row.corners,"contacts":row.contacts,"max_tracking_error_m":row.max_tracking_error_m,"simulated_lap_seconds":row.lap_seconds})))
		check(bench.grid.get_child_count()==24 and bench.copy_button.visible,"Side-by-side results not complete")
		check(bench.grid.get_global_rect().end.y<=root.size.y and bench.menu_button.get_global_rect().end.y<=root.size.y,"Results UI does not fit")
		check("Average FPS" in bench.report_text and "Merged blocks loaded" in bench.report_text,"Copy text is missing rows")
	bench.retry_button.pressed.emit()
	for j in 3: await process_frame
	bench.cancel_button.pressed.emit()
	check(bench.state==bench.State.RESULTS and bench.results.visible and bench.passes.is_empty() and not play.auto_benchmark_throttle,"Cancel left a partial comparison or running craft")
	bench.menu_button.pressed.emit()
	menu=await wait_for_scene(FRONT)
	check(menu!=null,"Back to Menu did not exit benchmark")
	print("BLOCK_BENCHMARK_SMOKE: ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
