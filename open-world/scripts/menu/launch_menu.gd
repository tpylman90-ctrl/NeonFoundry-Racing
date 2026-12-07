extends Control

const GARAGE: = "res://scenes/garage/Walkthrough.tscn"
const BACKDROP: = preload("res://assets/menu/garage_title.jpg")
const GOLD: = Color("#efad59")
const INK: = Color("#11171b")
const PAPER: = Color("#f3eddf")

var enter_button: Button
var status: Label
var graphics_button: Button
var free_drive_button: Button
var block_benchmark_button: Button
var menu: Control
var loading: = false

func _ready() -> void :
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_process(false)
	menu = Control.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(menu)

	var backdrop: = TextureRect.new()
	backdrop.texture = BACKDROP
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var stack: = VBoxContainer.new()
	stack.position = Vector2(78, 159)
	stack.custom_minimum_size.x = 430
	stack.add_theme_constant_override("separation", 13)
	menu.add_child(stack)

	_text(stack, "NEON FOUNDRY", 47, PAPER)
	_text(stack, "RACING", 68, GOLD)
	_text(stack, "Hollow Creek · Chapter One", 22, PAPER)

	enter_button = Button.new()
	enter_button.text = "Hollow Creek Story"
	enter_button.custom_minimum_size = Vector2(242, 62)
	enter_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	enter_button.add_theme_font_size_override("font_size", 24)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		enter_button.add_theme_color_override(state, INK)
	enter_button.add_theme_stylebox_override("normal", _style(GOLD))
	enter_button.add_theme_stylebox_override("hover", _style(Color("#ffc781")))
	enter_button.add_theme_stylebox_override("pressed", _style(Color("#d18c43")))
	enter_button.add_theme_stylebox_override("disabled", _style(Color("#5d5750")))
	var focus: = _style(Color.TRANSPARENT)
	focus.set_border_width_all(2)
	focus.border_color = PAPER
	enter_button.add_theme_stylebox_override("focus", focus)
	enter_button.pressed.connect(func(): _enter_graphics_test("career"))
	stack.add_child(enter_button)
	status = _text(stack, "", 18, PAPER)
	var bench := HBoxContainer.new()
	bench.name = "TestingButtons"
	bench.add_theme_constant_override("separation", 12)
	stack.add_child(bench)
	free_drive_button = _testing_button("FreeDriveButton", "Free Drive")
	graphics_button = _testing_button("GraphicsTestButton", "Graphics Tests")
	block_benchmark_button = _testing_button("BlockBenchmarkButton", "Block Benchmark")
	bench.add_child(free_drive_button)
	bench.add_child(graphics_button)
	bench.add_child(block_benchmark_button)
	block_benchmark_button.pressed.connect(func(): _enter_graphics_test("block_benchmark"))
	free_drive_button.pressed.connect(func(): _enter_graphics_test("free_drive_b2"))

	var tests := _picker("GraphicsTestsPicker")
	_fill_picker(tests, ["Daylight","Night","v33 Baseline","Flight Lab","Country Tour","River Tour","Scenic Drives…","Homes Preview…","Asset credits","Open World Tuning","Dunbar Off-Trail Drive"])
	tests.add_theme_constant_override("v_separation", 12)
	graphics_button.pressed.connect(func(): tests.popup_centered(Vector2i(335, 0)))

	var scenic := _picker("ScenicDrivesPicker")
	_fill_picker(scenic, ["Trinity Materials Tour","West Hollow Roadfronts","Sunbreak Coast","Glasswater Lake","Red Dune Scenic Loop","Westwood & Farms"])
	var scenic_variants := ["trinity_materials","west_hollow_fronts","sunbreak_coast","glasswater_lake","red_dune","westwood"]
	scenic.id_pressed.connect(func(id:int): _enter_graphics_test(scenic_variants[id]))

	var homes := _picker("HomesPreviewPicker")
	_fill_picker(homes, ["Trinity Loft","Hollow Creek House"])
	homes.id_pressed.connect(func(id:int): _enter_graphics_test("home_trinity_flat" if id==0 else "home_prairie_house"))
	var asset_credits: = AcceptDialog.new()
	asset_credits.title = "Third-party asset credits"
	asset_credits.dialog_text = "Street Props Pack (Game Ready) by MadeByYeshe (CrazyDrPants).\nCreative Commons Attribution 4.0 International (CC BY 4.0).\nhttps://creativecommons.org/licenses/by/4.0/\nSource: crazydrpants.itch.io/street-props-pack\nSelected, regrouped, repivoted and resized for Neon Foundry Racing.\n\nUrban buildings and surfaces: Kenney, Poly Haven and ambientCG (CC0).\nFull asset credits are included in the source kit."
	add_child(asset_credits)
	var variants := ["day","v30","plain","flight_lab","country_tour","river_tour"]
	tests.id_pressed.connect(func(id:int):
		if id<variants.size():
			_enter_graphics_test(variants[id])
		elif id==6:
			scenic.call_deferred("popup_centered",Vector2i(335,0))
		elif id==7:
			homes.call_deferred("popup_centered",Vector2i(335,0))
		elif id==8:
			asset_credits.call_deferred("popup_centered",Vector2i(580,260))
		elif id==9:
			_enter_graphics_test("free_drive_tuning")
		elif id==10:
			_enter_graphics_test("free_drive_dunbar"))

	var splash: = ColorRect.new()
	splash.color = INK
	add_child(splash)
	splash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	splash.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mark: = VBoxContainer.new()
	center.add_child(mark)
	var logo: = _text(mark, "N F R", 66, GOLD)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text(mark, "NEON FOUNDRY RACING", 20, PAPER)

	enter_button.disabled = true
	graphics_button.disabled = true
	free_drive_button.disabled = true
	block_benchmark_button.disabled = true
	await get_tree().create_timer(0.8).timeout
	var fade: = create_tween()
	fade.tween_property(splash, "modulate:a", 0.0, 0.26)
	await fade.finished
	splash.queue_free()
	enter_button.disabled = false
	graphics_button.disabled = false
	free_drive_button.disabled = false
	block_benchmark_button.disabled = false
	if not OS.has_feature("mobile"):
		enter_button.grab_focus()

func _testing_button(id:String, title:String)->Button:
	var button:=Button.new()
	button.name=id
	button.text=title
	button.custom_minimum_size=Vector2(184,49)
	button.add_theme_font_size_override("font_size",20)
	button.add_theme_color_override("font_color",PAPER)
	button.add_theme_stylebox_override("normal",_style(Color("#1d252bdd")))
	button.add_theme_stylebox_override("hover",_style(Color("#3a4748")))
	button.add_theme_stylebox_override("pressed",_style(Color("#12191d")))
	return button

func _picker(id:String)->PopupMenu:
	var popup:=PopupMenu.new()
	popup.name=id
	popup.add_theme_font_size_override("font_size",20)
	popup.add_theme_constant_override("v_separation",10)
	add_child(popup)
	return popup

func _fill_picker(popup:PopupMenu, choices:Array)->void:
	for i in choices.size():
		popup.add_item(choices[i],i)

func _text(parent: Control, content: String, points: int, color: Color) -> Label:
	var label: = Label.new()
	label.text = content
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _style(color: Color) -> StyleBoxFlat:
	var style: = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(3)
	return style

func _enter_graphics_test(variant: = "day") -> void :
	if not loading and not enter_button.disabled:
		get_tree().set_meta("nfr_graphics_test", variant)
		_enter_garage()

func _enter_garage() -> void :
	if enter_button.disabled or loading:
		return
	var result: = ResourceLoader.load_threaded_request(GARAGE)
	if result != OK:
		get_tree().remove_meta("nfr_graphics_test")
		status.text = "Garage could not open. Try again."
		return
	loading = true
	enter_button.disabled = true
	graphics_button.disabled = true
	free_drive_button.disabled = true
	block_benchmark_button.disabled = true
	status.text = "Loading garage…"
	set_process(true)

func _process(_delta: float) -> void :
	match ResourceLoader.load_threaded_get_status(GARAGE):
		ResourceLoader.THREAD_LOAD_LOADED:
			var garage: = ResourceLoader.load_threaded_get(GARAGE) as PackedScene
			if garage != null and get_tree().change_scene_to_packed(garage) == OK:
				set_process(false)
				return
			_garage_load_failed()
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_garage_load_failed()

func _garage_load_failed() -> void :
	set_process(false)
	loading = false
	enter_button.disabled = false
	graphics_button.disabled = false
	free_drive_button.disabled = false
	block_benchmark_button.disabled = false
	get_tree().remove_meta("nfr_graphics_test")
	status.text = "Garage could not open. Try again."
