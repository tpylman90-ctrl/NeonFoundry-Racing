extends SceneTree
const FRONT:="res://scenes/menu/LaunchMenu.tscn"
var failures:=0

func _initialize()->void: run.call_deferred()
func verify(ok:bool,reason:String)->void:
	if not ok:
		failures+=1
		push_error(reason)

func frames(count:int)->void:
	for i in count: await process_frame

func await_scene(file:String)->Node:
	var deadline:=Time.get_ticks_msec()+15000
	while Time.get_ticks_msec()<deadline:
		if current_scene and current_scene.scene_file_path==file: return current_scene
		OS.delay_msec(5) # Fixed-FPS headless frames otherwise outrun the resource worker.
		await process_frame
	verify(false,"Timed out loading "+file)
	return null

func run()->void:
	root.size=Vector2i(1280,720)
	var test_save:="user://exotic_menu_regression_%s.cfg"%Time.get_ticks_usec()
	OS.set_environment("FOUNDRY_SAVE_PATH",test_save)
	var config:=ConfigFile.new()
	config.set_value("profile","version",1)
	config.set_value("profile","credits",711)
	config.set_value("profile","craft","yardbird")
	verify(config.save(test_save)==OK,"Fixture save could not be written.")
	var before:=FileAccess.get_file_as_bytes(test_save)
	change_scene_to_file(FRONT)
	await process_frame
	await process_frame
	var launch:=current_scene
	await frames(76)
	var bottom:HBoxContainer=launch.find_child("TestingButtons",true,false)
	verify(bottom.get_child_count()==3 and bottom.get_child(0).text=="Free Drive" and bottom.get_child(1).text=="Graphics Tests" and bottom.get_child(2).text=="Block Benchmark","Preview footer controls are visible.")
	verify(launch.enter_button.text=="Hollow Creek Story" and not launch.enter_button.disabled,"Story remains available.")
	var tests:PopupMenu=launch.get_node("GraphicsTestsPicker")
	launch.graphics_button.pressed.emit()
	await frames(2)
	verify(tests.visible and tests.item_count==11 and tests.get_item_text(9)=="Open World Tuning" and tests.get_item_text(10)=="Dunbar Off-Trail Drive","Graphics Tests opens comparisons, previews, and credits.")
	for i in 3:
		verify(tests.get_item_text(i)==["Daylight","Night","v33 Baseline"][i],"Core graphic comparisons retained.")
	tests.hide()
	tests.id_pressed.emit(6)
	await frames(3)
	var scenic:PopupMenu=launch.get_node("ScenicDrivesPicker")
	verify(scenic.visible and scenic.item_count==6 and scenic.get_item_text(2)=="Sunbreak Coast","Scenic drives still reachable.")
	scenic.hide()
	launch.free_drive_button.pressed.emit()
	var play:=await await_scene(launch.GARAGE)
	if play==null:
		quit(1)
		return
	await frames(6)
	verify(play.exotic_free_drive and play.driving and play.chase.current,"Free Drive starts directly behind the wheel.")
	verify(play.clean_free_drive and play.view.visible and play.minimap.visible and play.return_button.visible,"Free Drive keeps Camera, map and exit.")
	for button:Button in [play.look_button,play.sidewalk_button,play.chase_mode_button,play.visibility_button,play.shadow_button,play.stream_button,play.depot_button,play.feed_route_button,play.block_button]:
		verify(not button.visible,"Free Drive displays a graphics tuning button.")
	play._toggle_look()
	play._toggle_detail_ranges()
	verify(not play.dusk_on and not play.world.region.metro.detail_ranges_enabled,"Hidden tuning cannot mutate Free Drive from hotkeys.")
	verify(play.profile.craft=="b2_terrain" and play.profile.path.is_empty() and not play.career,"Fresh in-memory B2 loaner.")
	verify(play.craft_visual.has_meta("hull") and play.craft_visual.get_meta("owned_craft")=="b2_terrain","The actual B2 loaded, not the Yardbird fallback.")
	verify(play.flight.rank=="B" and is_equal_approx(play.flight.ceiling,24.0) and play.lift_pad.visible,"B-Class flight and touch lift are available.")
	verify(play.cockpit.position.x<-.2 and play.cockpit.position.y>.65 and play.cockpit.position.y<1.0,"B2 view sits inside the left-hand cockpit.")
	var at:Vector3=play.craft.position
	verify(play.world.region.metro.clearance(Vector2(at.x,at.z))<0.,"Free Drive spawns on a paved street.")
	play.throttle_finger=1
	play.lift_finger=2
	for i in 155: await physics_frame
	verify(play.flight.airborne and play.craft.position.y>at.y+6. and play.craft.position.distance_to(at)>23.,"Craft accelerates and takes off in the real world.")
	verify(play.profile.earn(77) and play.profile.balance==77,"Sandbox can update credits locally without saving.")
	verify(FileAccess.get_file_as_bytes(test_save)==before,"Exotic session never touches the real save.")
	play.return_button.pressed.emit()
	launch=await await_scene(FRONT)
	if launch==null:
		quit(1)
		return
	await frames(76)
	var garage:String=launch.GARAGE
	tests=launch.get_node("GraphicsTestsPicker")
	tests.id_pressed.emit(1)
	play=await await_scene(garage)
	if play!=null:
		verify(play.get_node_or_null("GraphicsTest")!=null and play.dusk_on,"Night comparison still opens.")
		verify(play.profile.craft=="yardbird" and not play.exotic_free_drive,"Graphics comparison uses its own non-Exotic test profile.")
	if play!=null:
		change_scene_to_file(FRONT)
		launch=await await_scene(FRONT)
		if launch!=null:
			await frames(76)
			tests=launch.get_node("GraphicsTestsPicker")
			tests.id_pressed.emit(9)
			play=await await_scene(garage)
			if play!=null:
				verify(play.exotic_free_drive and not play.clean_free_drive and play.profile.craft=="axiom_codex_helix","Tuning retains the Exotic comparison route.")
				for button:Button in [play.look_button,play.sidewalk_button,play.chase_mode_button,play.visibility_button,play.shadow_button,play.stream_button,play.depot_button,play.feed_route_button,play.block_button]:
					verify(button.visible,"Open World Tuning lost a settings button.")
	verify(FileAccess.get_file_as_bytes(test_save)==before,"Save unchanged after returning to main menu.")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save))
	print("EXOTIC_MENU_SMOKE: ", "PASS" if failures==0 else "FAIL", " | failures=",failures)
	quit(int(failures>0))
