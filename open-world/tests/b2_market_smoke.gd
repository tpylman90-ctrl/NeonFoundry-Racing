extends SceneTree
const GAME := "res://scenes/garage/Walkthrough.tscn"
const ID := "b2_terrain"
const CATALOG := preload("res://scripts/market/catalog.gd")
const PROGRESS := preload("res://scripts/market/progress.gd")
const FIT := preload("res://scripts/world/library_craft.gd")
var failures := 0
var game:Node
func _initialize() -> void: run.call_deferred()
func check(ok:bool,reason:String)->void:
	if not ok:
		failures+=1
		push_error(reason)
func frames(n:int)->void:
	for i in n: await process_frame
func tap(button:Button)->void:
	if button==null or button.disabled:
		check(false,"Shop button missing or disabled");return
	var point:=button.get_global_rect().get_center()
	for pressed:bool in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=0
		e.position=point
		e.pressed=pressed
		root.push_input(e,true)
	await frames(3)
func find_row(which:String)->Button:
	var button:=game.shop_panel.rows.find_child(which+ID,true,false) as Button
	if button==null: return null
	var scroll:=game.shop_panel.rows.get_parent() as ScrollContainer
	scroll.ensure_control_visible(button)
	await frames(2)
	return button
func check_mesh(view:Node3D)->bool:
	if view==null:return false
	var painted:=0
	for item:MeshInstance3D in view.find_children("*","MeshInstance3D",true,false):
		if item.mesh==null:continue
		for i in item.mesh.get_surface_count():
			var mat:=item.mesh.surface_get_material(i) as BaseMaterial3D
			if mat!=null and "painted door graphic" in mat.resource_name and mat.albedo_texture!=null:painted+=1
	return painted==2 and view.find_child("LandingHip_Front_L",true,false)!=null
func at_counter()->void:
	game.player.position=game.interior.position+game.interior.counter_point+Vector3.UP*.91
	check(game._market_target()=="counter:craft","Talon sales counter is not reachable")
	game._market_action()
	await frames(3)
	check(CATALOG.maker_of(ID)=="Merritt Motor Works","B2 must use its fictional manufacturer")
	var maker: Button = game.shop_panel.maker_buttons.get("Merritt Motor Works")
	check(is_instance_valid(maker) and maker.text=="Merritt","Talon must show the Merritt maker filter")
	if not is_instance_valid(maker): return
	await tap(maker)
	await tap(game.shop_panel.class_buttons["B"])
	check(game.shop_panel.rows.find_children("MarketAction_*","Button",true,false).size()==1,"Merritt's B class must show just the B2 Terrain")
func run()->void:
	root.size=Vector2i(1280,720)
	var save:="user://b2-market-%d.cfg"%Time.get_ticks_usec()
	OS.set_environment("FOUNDRY_SAVE_PATH",save)
	var profile:=PROGRESS.new(save)
	check(profile.earn(2100),"Could not prepare fixture wallet")
	change_scene_to_file(GAME)
	await frames(4)
	game=current_scene
	check(game.profile.craft=="yardbird" and not game.profile.is_owned(ID),"B2 was unlocked in existing profile")
	check(not ResourceLoader.has_cached(CATALOG.ITEMS[ID].model),"B2 loads eagerly in story garage")
	game.parked_shop="craft"
	game._enter_market("craft")
	await frames(3)
	check(game.inside_shop=="craft","Could not enter Talon Motors")
	await at_counter()
	var preview:=await find_row("MarketPreview_")
	await tap(preview)
	var pad:Node3D=game.interior.showcase
	check(pad.get_child_count()==1 and pad.get_child(0).get_meta("display_craft","")==ID,"B2 preview did not replace the single rotating pad")
	check(check_mesh(pad.get_child(0)),"Talon preview lost original B2 paint or landing geometry")
	check(not game.profile.is_owned(ID) and game.profile.balance==2100,"Show on pad spends money")
	await at_counter()
	var buy:=await find_row("MarketAction_")
	check(buy!=null and buy.text=="Buy · 2080 CR","B-Class B2 listing or price missing")
	await tap(buy)
	var again:=PROGRESS.new(save)
	check(again.craft==ID and again.is_owned(ID) and again.balance==20,"Touch purchase failed to equip/save/charge")
	check(game.profile.craft==ID and game.profile.factory_livery(),"Purchased factory paint not protected")
	check(check_mesh(game.craft_visual),"Purchased model fell back or lost its textures")
	check(game.flight.rank=="B" and is_equal_approx(game.flight.ceiling,24.0),"Incorrect B-Class physics")
	var size:Vector3=game.craft_visual.get_meta("hull")
	check(size.z>2.95 and size.z<3.06 and size.x<1.7,"B2 does not fit the stock pad footprint")
	check(FIT._mesh_bounds(game.craft_visual).has_point(game.cockpit.position),"B2 cockpit eye is outside the hull")
	check(not game.profile.use_item("orchid",true).ok and game.profile.balance==20,"Factory teal should not be overwritten")
	check(game.profile.use_item(ID,false).ok and game.profile.balance==20,"Re-equipping the B2 spent money")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save))
	print("B2_MARKET ", "PASS" if failures==0 else "FAIL", " | 2080 CR | Class B | textured display and road fit, saved ownership")
	quit(int(failures>0))
