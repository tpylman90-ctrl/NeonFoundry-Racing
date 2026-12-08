extends PanelContainer
## Paused world atlas. Its index is rebuilt from live destination data, not streamed nodes.
signal dismissed
signal waypoint_changed(row: Dictionary)
const MAP := preload("res://scripts/world/world_map_canvas.gd")
const METRO := preload("res://scripts/world/metro_plan.gd")
const REGION := preload("res://scripts/world/region_plan.gd")
const CITY := preload("res://scripts/world/city_layout.gd")
const MINIMAP := preload("res://scripts/world/city_minimap.gd")
const SCENIC := preload("res://scripts/world/scenic_sites.gd")
const HOME := preload("res://scripts/housing/home_catalog.gd")
const MARKET := preload("res://scripts/market/catalog.gd")
const CATS := ["All","Districts","Shops","Homes","Exploration","Races"]
const DISTRICTS := ["TR","ST","EL","UN","AV","PC"]
const REGION_NAMES := {"CE":"Cedar Estates","IR":"Iron Ridge","RP":"Redline Park Circuit","JP":"Juniper Lookout","CQ":"Crown Quarter"}
const LANES := {
	"EM":"Elm East Marina","EO":"North Elm Overlook","WH":"West Hollow Cottages",
	"WE":"West Hollow Elementary","PF":"Prairie Ridge Farm","CW":"Stockyard Cable Works",
	"RS":"Rail Belt Stores","MS":"Mill Creek Square","MC":"Mill Creek School",
	"PO":"Prairie Orchard Stand","QH":"Quarry Hills Weigh Station","DT":"Red Dune Travel Stop",
	"JT":"Juniper Trailhead","PW":"Prairie Ridge Walk","DW":"Sunbreak Dune Walk",
	"WS":"Copper Basin Wind Station"
}
var all_rows: Array[Dictionary] = []
var index_rows: Array[Dictionary] = []
var atlas: Control
var search: LineEdit
var category: OptionButton
var results: ScrollContainer
var list_box: VBoxContainer
var place_buttons: Array[Button] = []
var count: Label
var details: Label
var pin_button: Button
var clear_button: Button
var dismiss_button: Button
var selected: Dictionary = {}
var marked: Dictionary = {}

static func _row(id: String, code: String, title: String, group: String, at: Vector2, color: Color, hint: String) -> Dictionary:
	return {"id":id,"code":code,"name":title,"category":group,"p":at,"color":color,"hint":hint}

static func index(lanes: Array, starts: Dictionary, landmarks: Array) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var named_routes := SCENIC.OUTPOSTS.merged(SCENIC.ROADSIDE.STOPS).merged(SCENIC.TOWN.SITES).merged(SCENIC.GREEN.SITE)
	for code: String in METRO.PINS:
		var p: Vector2 = METRO.PINS[code][0]
		var title: String = METRO.PINS[code][2].to_lower().capitalize()
		var group := "Districts" if code in DISTRICTS else ("Shops" if code=="RS" else "Exploration")
		var hint := "Scenic destination"
		var official_lane: String = LANES.get(code,"")
		if named_routes.has(official_lane): hint=named_routes[official_lane][1]
		if code=="QH": title="Quarry Hills Scale"
		for lane: Dictionary in lanes:
			if lane.name==official_lane:
				p=lane.line[-1]
				hint+="  ·  Roadside access"
				break
		var key := ["TR","ST","EL","AV","UN","PC"].find(code)
		if key>=0:
			for landmark: Dictionary in landmarks:
				if int(landmark.id)==key:
					p=landmark.p
					for lane: Dictionary in lanes:
						if lane.has("destination") and lane.name==landmark.name:
							p=lane.line[-1]
							break
					break
			hint="Metro district"
		if code=="JT": hint="Meadow Run parking · Footpath through the hay field to the river"
		if code=="JR": hint="On foot from Juniper Trailhead (JT) · No road to the deck"
		if code in ["FG","PG"]: title=title.replace("Forge","FORGE")
		entries.append(_row("metro:"+code,code,title,group,p,METRO.PINS[code][1],hint))
	for lane: Dictionary in lanes:
		if lane.has("destination") or lane.name in LANES.values(): continue
		var extra_code: String = "WR" if lane.name=="Westwood Ranger Post" else ("MF" if lane.name=="Mill Creek Field Station" else "•")
		entries.append(_row("access:"+lane.name,extra_code,lane.name,"Exploration",lane.line[-1],Color("#b1c7a2"),named_routes[lane.name][1] if named_routes.has(lane.name) else "Roadside access"))
	for data: Dictionary in METRO.TRAILER_PARKS:
		entries.append(_row("park:"+data.code,data.code,data.name.to_lower().capitalize(),"Homes",data.center,Color("#e0be85"),data.entry))
	for code: String in REGION.PINS:
		var group := "Races" if code=="RP" else "Districts"
		entries.append(_row("region:"+code,code,REGION_NAMES[code],group,REGION.PINS[code][0],REGION.PINS[code][1],"Regional landmark"))
	for id: String in MARKET.PLACES:
		var data: Dictionary = MARKET.PLACES[id]
		entries.append(_row("shop:"+id,data.short,data.name,"Shops" if id!="courier" else "Exploration",MINIMAP.pin_world(id),data.color,data.hint.capitalize()))
	for id: String in HOME.HOMES:
		var data: Dictionary = HOME.HOMES[id]
		entries.append(_row("home:"+id,data.code,data.name,"Homes",data.bay,data.color,data.address))
	for id: String in HOME.RACES:
		var data: Dictionary = HOME.RACES[id]
		var route := HOME.route(id)
		var start: Vector2 = starts.get(id,route[0])
		entries.append(_row("race:"+id,"R",data.name,"Races",start,Color("#ffa898"),data.route+"  ·  Start"))
	entries.append(_row("garage","G","Foundry Garage","Homes",CITY.GARAGE,Color("#e8cc9e"),"Foundry Avenue"))
	entries.sort_custom(func(a:Dictionary,b:Dictionary)->bool: return a.name.naturalnocasecmp_to(b.name)<0)
	return entries

func _button(title: String, parent: Container, action: Callable, width:=0.) -> Button:
	var b := Button.new()
	b.text=title
	b.custom_minimum_size=Vector2(width,44)
	b.add_theme_font_size_override("font_size",18)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_WHEN_PAUSED
	mouse_filter=Control.MOUSE_FILTER_STOP
	var backdrop := StyleBoxFlat.new()
	backdrop.bg_color=Color("#111c24")
	backdrop.content_margin_left=20
	backdrop.content_margin_right=20
	backdrop.content_margin_top=15
	backdrop.content_margin_bottom=14
	add_theme_stylebox_override("panel",backdrop)
	var body:=VBoxContainer.new()
	body.add_theme_constant_override("separation",10)
	add_child(body)
	var top:=HBoxContainer.new()
	var views:=HBoxContainer.new()
	views.add_theme_constant_override("separation",14)
	views.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(top)
	body.add_child(views)
	var h:=Label.new()
	h.text="WORLD MAP"
	h.add_theme_font_size_override("font_size",29)
	h.add_theme_color_override("font_color",Color("#f2dfc1"))
	h.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(h)
	dismiss_button=_button("Resume",top,func(): dismissed.emit(),112.)
	var left:=VBoxContainer.new()
	left.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	views.add_child(left)
	atlas=MAP.new()
	atlas.name="Atlas"
	atlas.mouse_filter=Control.MOUSE_FILTER_STOP
	atlas.size_flags_vertical=Control.SIZE_EXPAND_FILL
	left.add_child(atlas)
	atlas.pin_picked.connect(_pick)
	var tools_bar:=HBoxContainer.new()
	left.add_child(tools_bar)
	_button("−",tools_bar,func():atlas.zoom_by(1./1.45),47.)
	_button("+",tools_bar,func():atlas.zoom_by(1.45),47.)
	_button("Fit world",tools_bar,func():atlas.focus_on(MAP.AREA.get_center(),1.),105.)
	_button("My location",tools_bar,func():atlas.focus_on(atlas.player,4.),111.)
	var legend:=Label.new()
	legend.text="▲ You   • Places   ◯ Waypoint"
	legend.add_theme_font_size_override("font_size",15)
	legend.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	legend.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	tools_bar.add_child(legend)
	var right:=VBoxContainer.new()
	right.custom_minimum_size.x=365
	right.add_theme_constant_override("separation",6)
	views.add_child(right)
	search=LineEdit.new()
	search.name="PlaceSearch"
	search.placeholder_text="Search name, pin code or road"
	search.clear_button_enabled=true
	search.add_theme_font_size_override("font_size",19)
	search.custom_minimum_size.y=44
	search.text_changed.connect(func(_value:String):_filter())
	right.add_child(search)
	category=OptionButton.new()
	category.name="PlaceCategory"
	category.custom_minimum_size.y=42
	category.add_theme_font_size_override("font_size",18)
	for title: String in CATS: category.add_item(title)
	category.item_selected.connect(func(_value:int):_filter())
	right.add_child(category)
	count=Label.new()
	count.add_theme_color_override("font_color",Color("#98b7bc"))
	right.add_child(count)
	results=ScrollContainer.new()
	results.name="LocationIndex"
	results.size_flags_vertical=Control.SIZE_EXPAND_FILL
	results.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(results)
	list_box=VBoxContainer.new()
	list_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation",4)
	results.add_child(list_box)
	details=Label.new()
	details.custom_minimum_size.y=75
	details.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	details.add_theme_color_override("font_color",Color("#c6dad7"))
	details.add_theme_font_size_override("font_size",17)
	right.add_child(details)
	var pin_bar:=HBoxContainer.new()
	right.add_child(pin_bar)
	pin_button=_button("Set waypoint",pin_bar,_mark,166.)
	clear_button=_button("Clear waypoint",pin_bar,_clear,155.)
	hide()

func present(pos: Vector3, forward: Vector3) -> void:
	atlas.player=Vector2(pos.x,pos.z)
	atlas.heading=Vector2(forward.x,forward.z)
	atlas.grab=-2
	if selected.is_empty(): atlas.focus_on(MAP.AREA.get_center(),1.)
	_filter()
	show()
	dismiss_button.grab_focus()

func _filter() -> void:
	index_rows.clear()
	for b: Button in place_buttons:
		list_box.remove_child(b)
		b.queue_free()
	place_buttons.clear()
	var query:=search.text.to_lower().strip_edges()
	var cat: String=CATS[category.selected]
	for row:Dictionary in all_rows:
		if cat!="All" and cat!=row.category: continue
		var field: String = ("%s %s %s %s" % [row.name,row.code,row.hint,row.category]).to_lower()
		var matches:=true
		for word in query.split(" ",false):
			if not field.contains(word): matches=false
		if not matches: continue
		index_rows.append(row)
		var entry:=_button("%s   %s" % [row.code,row.name],list_box,_select.bind(row))
		entry.alignment=HORIZONTAL_ALIGNMENT_LEFT
		entry.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		entry.add_theme_color_override("font_color",row.color.lightened(.18))
		entry.toggle_mode=true
		entry.set_pressed_no_signal(row.id==selected.get("id",""))
		place_buttons.append(entry)
	count.text="%d locations" % index_rows.size() if not index_rows.is_empty() else "No matches. Try another name or category."
	atlas.rows=index_rows
	atlas.queue_redraw()
	_refresh_details()

func _pick(id: String) -> void:
	for i in index_rows.size():
		if index_rows[i].id!=id: continue
		_select(index_rows[i])
		results.ensure_control_visible(place_buttons[i])
		return

func _select(row: Dictionary) -> void:
	selected=row
	for i in index_rows.size():
		place_buttons[i].set_pressed_no_signal(index_rows[i].id==row.id)
	atlas.picked=row.id
	atlas.focus_on(row.p,maxf(atlas.zoom,2.4))
	_refresh_details()

func _refresh_details() -> void:
	clear_button.disabled=marked.is_empty()
	pin_button.disabled=selected.is_empty()
	if selected.is_empty():
		details.text="Choose a place in the index or tap a map dot."
		return
	var meters: float = atlas.player.distance_to(selected.p)
	var distance: String = "%d m" % roundi(meters) if meters<1000. else "%.2f km" % (meters/1000.)
	details.text="%s  ·  %s away\n%s" % [selected.name,distance,selected.hint]

func _mark() -> void:
	if selected.is_empty(): return
	marked=selected
	atlas.pinned=marked.id
	atlas.queue_redraw()
	waypoint_changed.emit(marked)
	_refresh_details()

func _clear() -> void:
	marked={}
	atlas.pinned=""
	atlas.queue_redraw()
	waypoint_changed.emit(marked)
	_refresh_details()

func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo: return
	if event.physical_keycode==KEY_ESCAPE or (event.physical_keycode==KEY_M and not search.has_focus()):
		get_viewport().set_input_as_handled()
		dismissed.emit()
