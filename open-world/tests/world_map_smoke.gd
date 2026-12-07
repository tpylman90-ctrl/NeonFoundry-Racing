extends SceneTree
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, explanation: String) -> void:
	if condition: return
	failures += 1
	push_error(explanation)

func tap(where: Vector2, on: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = where
	event.pressed = on
	root.push_input(event,true)

func click(where: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position=where
	root.push_input(move,true)
	for on in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=where
		event.pressed=on
		root.push_input(event,true)

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.pressed=true
	event.physical_keycode=code
	root.push_input(event,true)

func run() -> void:
	root.size=Vector2i(1152,648)
	set_meta("nfr_graphics_test","free_drive_exotic")
	change_scene_to_file("res://scenes/garage/Walkthrough.tscn")
	for i in 4: await process_frame
	var game := current_scene
	if not is_instance_valid(game) or game.world_atlas==null:
		check(false,"World atlas not present in playable session")
		quit(1)
		return
	var map: Control=game.world_atlas
	var minimap: Control=game.minimap
	check(game.clean_free_drive and game.driving and not map.visible,"Free Drive atlas should start closed")
	var location := minimap.get_global_rect().get_center()
	tap(location,true)
	tap(location,false)
	for i in 3: await process_frame
	check(map.visible and paused,"Tapping the minimap should pause and open the map")
	check(map.all_rows.size()>=49,"Location index is incomplete")
	check(is_equal_approx(map.size.x,root.get_visible_rect().size.x),"Atlas does not fill the game view")
	check(map.atlas.size.x>=500 and map.results.size.y>=250,"Map or results do not fit the landscape layout")
	map.search.text="wind station"
	map.search.text_changed.emit(map.search.text)
	check(map.index_rows.size()==1,"Text search should find the Copper Basin stop")
	if map.index_rows.size()==1:
		for i in 3: await process_frame
		click(map.place_buttons[0].get_global_rect().get_center())
		await process_frame
		check(map.selected.get("id","")=="metro:WS","Wrong result selected for wind station")
		for row: Dictionary in game.world.region.metro.destination_lanes:
			if row.name=="Copper Basin Wind Station":
				check((map.selected.get("p",Vector2.INF) as Vector2).distance_to(row.line[-1])<.06,"Pin does not point to actual parking")
		check(map.atlas.project(map.selected.get("p",Vector2.INF)).distance_to(map.atlas.size*.5)<.1,"Index did not center map on result")
		click(map.pin_button.get_global_rect().get_center())
		await process_frame
		check(minimap.waypoint_active and minimap.waypoint_position==map.selected.get("p",Vector2.INF),"Waypoint not transferred to driving map")
	map.search.text="zzzz"
	map.search.text_changed.emit(map.search.text)
	check(map.place_buttons.size()==0,"No-results case should clear the index")
	map.search.text="red dune scenic loop"
	map.search.text_changed.emit(map.search.text)
	check(map.place_buttons.size()==2,"Road search should list both Red Dune roadside stops")
	map.search.text=""
	map.category.select(2)
	map.category.item_selected.emit(2)
	check(map.place_buttons.size()>=4,"Shop filter missed the core city shops")
	for row: Dictionary in map.index_rows:
		check(row.category=="Shops","Shop filter returned a non-shop")
	key(KEY_ESCAPE)
	await process_frame
	check(not paused and not map.visible and minimap.waypoint_active,"Closing the map should resume and keep the waypoint")
	game.driving=false
	game._set_drive_ui(false)
	await process_frame
	check(game.on_foot_map.visible,"No world map button when walking")
	tap(game.on_foot_map.get_global_rect().get_center(),true)
	tap(game.on_foot_map.get_global_rect().get_center(),false)
	await process_frame
	check(paused and map.visible,"Map cannot open from on-foot HUD")
	map.clear_button.pressed.emit()
	check(not minimap.waypoint_active,"Waypoint failed to clear")
	click(map.dismiss_button.get_global_rect().get_center())
	await process_frame
	check(not paused and not map.visible,"Resume button did not close the map")
	print("WORLD_MAP: ",("PASS" if failures==0 else "FAIL")," | ",map.all_rows.size()," indexed destinations")
	quit(int(failures>0))
